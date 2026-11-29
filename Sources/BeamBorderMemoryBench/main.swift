import AppKit
import BeamBorder
import Darwin

setvbuf(stdout, nil, _IONBF, 0)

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

print("pid=\(getpid())")
print(String(format: "start footprint=%.2fMB malloc=%.2fMB", footprintMB(), mallocMB()))

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let host = NSView(frame: NSRect(x: 0, y: 0, width: 420, height: 240))
host.wantsLayer = true
host.layer?.backgroundColor = NSColor.black.cgColor

let window = NSWindow(contentRect: host.frame, styleMask: [.borderless],
                      backing: .buffered, defer: false)
window.isOpaque = false
window.backgroundColor = .clear
window.contentView = host
window.orderFrontRegardless()

print("pid=\(getpid())")
print(String(format: "start footprint=%.2fMB malloc=%.2fMB", footprintMB(), mallocMB()))

func makeBeam() -> BeamBorderView {
    let view = BeamBorderView()
    view.frame = host.bounds
    view.configuration.shape = .rounded(18)
    view.isActive = true
    host.addSubview(view)
    return view
}

func run(phase: String, seconds: Double, eachSecond: ((Int) -> Void)? = nil) {
    let start = Date()
    var tick = 0
    var next = 0.0
    while Date().timeIntervalSince(start) < seconds {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
        let elapsed = Date().timeIntervalSince(start)
        if elapsed >= next {
            next += 1
            tick += 1
            eachSecond?(tick)
            let layers = host.layer.map(layerCount) ?? 0
            print(String(format: "t=%5.1f phase=%@ footprint=%.2fMB malloc=%.2fMB layers=%d",
                         elapsed, phase, footprintMB(), mallocMB(), layers))
        }
    }
}

run(phase: "baseline", seconds: 2)

var one: BeamBorderView? = makeBeam()
run(phase: "one-active", seconds: 8)

run(phase: "toggling", seconds: 6) { tick in
    one?.isActive = tick % 2 == 0
}
one?.removeFromSuperview()
one = nil

var many: [BeamBorderView] = []
for _ in 0..<10 { many.append(makeBeam()) }
run(phase: "ten-active", seconds: 5)
many.forEach { $0.removeFromSuperview() }
many.removeAll()

@discardableResult
func churn(_ count: Int, pooled: Bool) -> (footprint: Double, malloc: Double) {
    let beforeFootprint = footprintMB()
    let beforeMalloc = mallocMB()
    for index in 0..<count {
        let body = {
            let view = makeBeam()
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.03))
            view.removeFromSuperview()
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }
        if pooled {
            autoreleasepool(invoking: body)
        } else {
            body()
        }
        if index % 25 == 24 {
            print(String(format: "churn-%@=%d footprint=%.2fMB malloc=%.2fMB",
                         pooled ? "pooled" : "unpooled", index + 1, footprintMB(), mallocMB()))
        }
    }
    return (footprintMB() - beforeFootprint, mallocMB() - beforeMalloc)
}

let pooled = churn(50, pooled: true)
print(String(format: "churn-pooled-total delta_footprint=%.2fMB delta_malloc=%.2fMB",
             pooled.footprint, pooled.malloc))
let unpooled = churn(50, pooled: false)
print(String(format: "churn-unpooled-total delta_footprint=%.2fMB delta_malloc=%.2fMB",
             unpooled.footprint, unpooled.malloc))

final class WeakView {
    weak var value: BeamBorderView?
    init(_ value: BeamBorderView) { self.value = value }
}

var weakBoxes: [WeakView] = []
for _ in 0..<50 {
    autoreleasepool {
        let view = makeBeam()
        weakBoxes.append(WeakView(view))
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.03))
        view.removeFromSuperview()
    }
}
RunLoop.main.run(until: Date().addingTimeInterval(0.5))
let alive = weakBoxes.filter { $0.value != nil }.count
print("weak-churn alive=\(alive)/50")

run(phase: "idle-after", seconds: 3)
print(String(format: "final footprint=%.2fMB malloc=%.2fMB",
             footprintMB(), mallocMB()))

if let flag = CommandLine.arguments.firstIndex(of: "--hold") {
    let seconds = CommandLine.arguments.count > flag + 1
        ? Double(CommandLine.arguments[flag + 1]) ?? 30
        : 30
    print("holding \(seconds)s for external tools")
    RunLoop.main.run(until: Date().addingTimeInterval(seconds))
}

print("bench done")
