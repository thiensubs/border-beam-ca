import AppKit
import BeamBorder
import ImageIO
import UniformTypeIdentifiers
import Darwin

setvbuf(stdout, nil, _IONBF, 0)

func usage() {
    print("""
    BeamBorderGif — render the beam as an animated GIF (or a single PNG frame).

    Usage:
      BeamBorderGif --out beam.gif [--size 420x240] [--frames 24] [--ms 100]
                    [--palette neon|aurora|sunset|single] [--shape rounded|circle|capsule]
      BeamBorderGif --frame 0.25 --png frame.png [--size 420x240] [--palette neon]

    The GIF loops one lap of the beam. Frame count and delay are the only
    animation controls; everything else is the library's own look.
    """)
}

func parse(_ arguments: [String], _ key: String) -> String? {
    guard let index = arguments.firstIndex(of: key), index + 1 < arguments.count else { return nil }
    return arguments[index + 1]
}

func palette(_ name: String) -> [NSColor] {
    switch name {
    case "aurora": return BeamPalette.aurora
    case "sunset": return BeamPalette.sunset
    case "single": return BeamPalette.single(.systemTeal)
    default: return BeamPalette.neon
    }
}

func shape(_ name: String) -> BeamShape {
    switch name {
    case "circle": return .circle
    case "capsule": return .capsule
    default: return .rounded(18)
    }
}

func parseSize(_ text: String) -> CGSize {
    let parts = text.lowercased().split(separator: "x").compactMap { Double($0) }
    guard parts.count == 2 else { return CGSize(width: 420, height: 240) }
    return CGSize(width: parts[0], height: parts[1])
}

let arguments = CommandLine.arguments
if arguments.contains("--help") || arguments.count < 2 {
    usage()
    exit(arguments.contains("--help") ? 0 : 1)
}

let config = BeamConfiguration(shape: shape(parse(arguments, "--shape") ?? "rounded"),
                               colors: palette(parse(arguments, "--palette") ?? "neon"))
let size = parseSize(parse(arguments, "--size") ?? "420x240")

if let frameText = parse(arguments, "--frame"), let progress = Double(frameText),
   let out = parse(arguments, "--png"),
   let image = BeamSnapshot.image(size: size, progress: progress, configuration: config) {
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else { exit(1) }
    try? data.write(to: URL(fileURLWithPath: out))
    print("wrote \(out) (\(Int(size.width))x\(Int(size.height)) at t=\(progress))")
    exit(0)
}

let frames = Int(parse(arguments, "--frames") ?? "24") ?? 24
let ms = Int(parse(arguments, "--ms") ?? "100") ?? 100

var images: [CGImage] = []
images.reserveCapacity(frames)
for index in 0..<frames {
    let progress = Double(index) / Double(frames)
    guard let image = BeamSnapshot.image(size: size, progress: progress, configuration: config) else {
        print("failed to render frame \(index)")
        exit(1)
    }
    images.append(image)
}

// Optional: dump PNG frames for an external encoder (ffmpeg -> mp4/webm).
if let dir = parse(arguments, "--pngdir") {
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    for (index, image) in images.enumerated() {
        let rep = NSBitmapImageRep(cgImage: image)
        if let data = rep.representation(using: .png, properties: [:]) {
            let path = String(format: "%@/frame-%03d.png", dir, index)
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }
    print("wrote \(images.count) frames to \(dir)")
}

guard let out = parse(arguments, "--out") else {
    if parse(arguments, "--pngdir") == nil { usage() }
    exit(parse(arguments, "--pngdir") == nil ? 1 : 0)
}

guard let destination = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: out) as CFURL, UTType.gif.identifier as CFString, images.count, nil) else {
    print("cannot create GIF destination")
    exit(1)
}
let gifProperties = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary
CGImageDestinationSetProperties(destination, gifProperties)
for image in images {
    let frameProperties = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: Double(ms) / 1000.0]] as CFDictionary
    CGImageDestinationAddImage(destination, image, frameProperties)
}
guard CGImageDestinationFinalize(destination) else {
    print("cannot finalize GIF")
    exit(1)
}

let fileSize = (try? FileManager.default.attributesOfItem(atPath: out)[.size] as? Int) ?? 0
print("wrote \(out): \(frames) frames x \(Int(size.width))x\(Int(size.height)), \(ms) ms/frame, \(fileSize ?? 0) bytes")
