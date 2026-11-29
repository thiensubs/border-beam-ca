import AppKit
import BeamBorder
import Darwin

var failures = 0

func check(_ condition: Bool, _ name: String) {
    print(condition ? "PASS  \(name)" : "FAIL  \(name)")
    if !condition { failures += 1 }
}

let rect = CGRect(x: 4, y: 6, width: 120, height: 60)
for (name, shape) in [("rounded", BeamShape.rounded(18)), ("capsule", BeamShape.capsule),
                      ("circle", BeamShape.circle)] {
    let box = shape.path(in: rect).boundingBoxOfPath
    check(abs(box.width - rect.width) < 0.01 && abs(box.height - rect.height) < 0.01,
          "\(name) path fills its rect")
}

let top = BeamGeometry.point(at: 0)
check(abs(top.x - 0.5) < 1e-9 && abs(top.y) < 1e-9, "geometry 0 = top")
let right = BeamGeometry.point(at: 0.25)
check(abs(right.x - 1) < 1e-9 && abs(right.y - 0.5) < 1e-9, "geometry .25 = right")
let bottom = BeamGeometry.point(at: 0.5)
check(abs(bottom.x - 0.5) < 1e-9 && abs(bottom.y - 1) < 1e-9, "geometry .5 = bottom")
let left = BeamGeometry.point(at: 0.75)
check(abs(left.x) < 1e-9 && abs(left.y - 0.5) < 1e-9, "geometry .75 = left")

let palette = BeamPalette.neon
let stops = BeamGradient.stops(for: palette)
check(stops.colors.count == palette.count + 3, "gradient stop count")
check(stops.locations.count == stops.colors.count, "locations match colors")
check(stops.colors.first?.alpha == 0 && stops.colors.last?.alpha == 0,
      "gradient transparent at both ends")

let values = stops.locations.map(\.doubleValue)
check(values == values.sorted(), "locations ordered")
check(values.first == 0 && values.last == 1, "locations span 0...1")
check(abs(values[1] - BeamGradient.plateau) < 1e-9, "plateau at \(BeamGradient.plateau)")

let empty = BeamGradient.stops(for: [])
check(empty.colors.count == 4 && empty.locations.count == 4, "empty palette still valid")

let config = BeamConfiguration()
if case .rounded(let radius) = config.shape {
    check(abs(radius - 18) < 0.01, "default radius 18")
} else {
    check(false, "default shape is rounded")
}
check(config.colors.count == BeamPalette.neon.count, "default palette is neon")
check(config.timing.rotateDuration == 2.4 && config.timing.fade == 0.6, "default timing")
check(config.style.lineWidth == 1.5 && config.style.glowWidth == 7, "default style")

let beam = BeamBorderView()
check(beam.hitTest(.zero) == nil, "beam is click-through")
beam.isActive = true
check(beam.isActive, "isActive round-trips")
beam.speed = 2
check(beam.speed == 2, "speed round-trips")

if let frame = BeamSnapshot.image(size: CGSize(width: 200, height: 120), progress: 0.25) {
    check(frame.width == 200 && frame.height == 120, "snapshot renders at size")
    var bright = 0
    if let data = frame.dataProvider?.data as Data? {
        let bytes = [UInt8](data)
        for index in stride(from: 0, to: bytes.count - 3, by: 4) {
            if bytes[index] > 40 || bytes[index + 1] > 40 || bytes[index + 2] > 40 { bright += 1 }
        }
    }
    check(bright > 100, "snapshot has beam pixels (bright=\(bright))")
} else {
    check(false, "snapshot renders")
}

print(failures == 0 ? "\nAll checks passed." : "\n\(failures) check(s) failed.")
exit(failures == 0 ? 0 : 1)
