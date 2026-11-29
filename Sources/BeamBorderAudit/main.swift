import AppKit
import BeamBorder
import Darwin

setvbuf(stdout, nil, _IONBF, 0)

// MARK: - Measurement primitives

func now() -> Double {
    var ts = timespec()
    clock_gettime(CLOCK_UPTIME_RAW, &ts)
    return Double(ts.tv_sec) + Double(ts.tv_nsec) / 1e9
}

/// User + system CPU seconds consumed by this process so far.
func cpuSeconds() -> Double {
    var usage = rusage()
    getrusage(RUSAGE_SELF, &usage)
    let user = Double(usage.ru_utime.tv_sec) + Double(usage.ru_utime.tv_usec) / 1e6
    let sys = Double(usage.ru_stime.tv_sec) + Double(usage.ru_stime.tv_usec) / 1e6
    return user + sys
}

func footprintMB() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let result = withUnsafeMutablePointer(to: &info) { pointer in
        pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPointer in
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPointer, &count)
        }
    }
    return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1048576.0 : -1
}

func mallocMB() -> Double {
    var stats = malloc_statistics_t()
    malloc_zone_statistics(malloc_default_zone(), &stats)
    return Double(stats.size_in_use) / 1048576.0
}

func layerCount(_ layer: CALayer) -> Int {
    1 + (layer.sublayers ?? []).reduce(0) { $0 + layerCount($1) }
}

// MARK: - Window + host

print("pid=\(getpid())")

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let host = NSView(frame: NSRect(x: 0, y: 0, width: 420, height: 240))
host.wantsLayer = true
host.layer?.backgroundColor = NSColor.black.cgColor

let window = NSWindow(contentRect: host.frame, styleMask: [.borderless],
                      backing: .buffered, defer: false)
window.isOpaque = false
window.backgroundColor = .clear
window.level = .floating
window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
window.contentView = host
window.orderFrontRegardless()
window.makeKeyAndOrderFront(nil)

RunLoop.main.run(until: Date().addingTimeInterval(0.3))
let occlusionVisible = window.occlusionState.contains(.visible)
print("window visible=\(window.isVisible) occlusionVisible=\(occlusionVisible)")
if !occlusionVisible {
    print("NOTE: occlusionVisible=false -> an active beam is a STILL frame by design,")
    print("      so 'active-visible' CPU below measures the paused path, not the animation.")
}

func makeBeam() -> BeamBorderView {
    let view = BeamBorderView()
    view.frame = host.bounds
    view.configuration.shape = .rounded(18)
    view.isActive = true
    host.addSubview(view)
    return view
}

// MARK: - Phase measurement

struct PhaseResult {
    let name: String
    let wall: Double
    let cpu: Double
    let cpuPercent: Double
    let footprintMB: Double
    let mallocMB: Double
    let layers: Int
}

func runPhase(_ name: String, seconds: Double, during: (() -> Void)? = nil) -> PhaseResult {
    let wallStart = now()
    let cpuStart = cpuSeconds()
    let start = Date()
    while Date().timeIntervalSince(start) < seconds {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    during?()
    let wall = now() - wallStart
    let cpu = cpuSeconds() - cpuStart
    let layers = host.layer.map(layerCount) ?? 0
    return PhaseResult(name: name, wall: wall, cpu: cpu,
                       cpuPercent: cpu / wall * 100,
                       footprintMB: footprintMB(), mallocMB: mallocMB(), layers: layers)
}

func printPhase(_ result: PhaseResult) {
    print(String(format: "%-22s wall=%6.2fs cpu=%6.3fs cpu=%.2f%% footprint=%.2fMB malloc=%.2fMB layers=%d",
                 (result.name as NSString).utf8String!,
                 result.wall, result.cpu, result.cpuPercent,
                 result.footprintMB, result.mallocMB, result.layers))
}

// MARK: - Mount cost

func mountCost(count: Int) -> Double {
    let start = now()
    var views: [BeamBorderView] = []
    for _ in 0..<count {
        views.append(makeBeam())
    }
    // Spin until every view has actually mounted its layer tree.
    while true {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01))
        let mounted = views.allSatisfy { ($0.layer?.sublayers?.count ?? 0) >= 1 }
        if mounted || now() - start > 5 { break }
    }
    let cost = now() - start
    views.forEach { $0.removeFromSuperview() }
    return cost
}

print(String(format: "mount cost: 1=%.0fus 10=%.0fus 50=%.0fus (%.2f ms/beam @50)",
             mountCost(count: 1) * 1e6,
             mountCost(count: 10) * 1e6,
             mountCost(count: 50) * 1e6,
             mountCost(count: 50) / 50 * 1000))

// MARK: - Phases

printPhase(runPhase("idle-visible", seconds: 3))

var one: BeamBorderView? = makeBeam()
printPhase(runPhase("1-active-visible", seconds: 8))

RunLoop.main.run(until: Date().addingTimeInterval(0.2))
window.orderOut(nil)
printPhase(runPhase("1-active-hidden", seconds: 5))
window.orderFrontRegardless()
window.makeKeyAndOrderFront(nil)
RunLoop.main.run(until: Date().addingTimeInterval(0.2))

one?.speed = 2
printPhase(runPhase("1-active-speed2", seconds: 5))
one?.removeFromSuperview()
one = nil

var many: [BeamBorderView] = []
for _ in 0..<10 { many.append(makeBeam()) }
printPhase(runPhase("10-active-visible", seconds: 8))
many.forEach { $0.removeFromSuperview() }
many.removeAll()

printPhase(runPhase("idle-after", seconds: 3))

// Long-run stability: does a beam left active during a long job grow?
let longRun = makeBeam()
print("long-run: 1 active beam, footprint sampled every 5 s for 30 s")
let longStart = Date()
var sample = 0
while Date().timeIntervalSince(longStart) < 30 {
    RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    let elapsed = Date().timeIntervalSince(longStart)
    if elapsed >= Double(sample + 1) * 5 {
        sample += 1
        print(String(format: "  t=%4.0fs footprint=%.2fMB malloc=%.2fMB",
                     elapsed, footprintMB(), mallocMB()))
    }
}
longRun.removeFromSuperview()

// Frame rate: does the beam actually animate at the display refresh?
if #available(macOS 14.0, *) {
    let probeView = BeamBorderView()
    probeView.frame = host.bounds
    probeView.configuration.shape = .rounded(18)
    probeView.isActive = true
    host.addSubview(probeView)
    RunLoop.main.run(until: Date().addingTimeInterval(0.3))

    final class FrameCounter: NSObject {
        var count = 0
        @objc func tick(_ link: CADisplayLink) { count += 1 }
    }
    let counter = FrameCounter()
    let link = probeView.displayLink(target: counter, selector: #selector(FrameCounter.tick(_:)))
    link.add(to: .main, forMode: .common)
    let fpsStart = now()
    RunLoop.main.run(until: Date().addingTimeInterval(5))
    let fps = Double(counter.count) / (now() - fpsStart)
    link.invalidate()
    probeView.removeFromSuperview()
    print(String(format: "fps: 1 active beam over %.1f s = %.1f frames/s (%d frames)",
                 now() - fpsStart, fps, counter.count))
} else {
    print("fps probe skipped: NSView.displayLink needs macOS 14+")
}

print("audit done")
