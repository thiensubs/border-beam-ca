import AppKit
import BeamBorder

// A showcase scene: one beam case, rendered for `framesPerScene` frames at
// `fps`, then a hard cut to the next. `laps` > 1 makes the beam circle the
// border more than once in a scene (a "faster" look at the same frame rate).
struct Scene {
    let name: String
    let explainer: String
    let config: BeamConfiguration
    let laps: Double
}

let scenes: [Scene] = [
    Scene(name: "neon · rounded",
          explainer: "the signature look: a cyan-to-pink sweep on a rounded card",
          config: BeamConfiguration(shape: .rounded(18), colors: BeamPalette.neon),
          laps: 1),
    Scene(name: "aurora · capsule",
          explainer: "aurora hues wrap a capsule shape",
          config: BeamConfiguration(shape: .capsule, colors: BeamPalette.aurora),
          laps: 1),
    Scene(name: "sunset · circle",
          explainer: "a warm sunset ring traces a circle",
          config: BeamConfiguration(shape: .circle, colors: BeamPalette.sunset),
          laps: 1),
    Scene(name: "silver · very-light",
          explainer: "the very-light case: a whisper-thin silver line",
          config: BeamConfiguration(shape: .rounded(18),
                                    colors: BeamPalette.single(NSColor(calibratedWhite: 0.85, alpha: 1)),
                                    style: BeamStyle(lineWidth: 1, glowWidth: 6, glowOpacity: 0.12)),
          laps: 1),
    Scene(name: "bold · thick-glow",
          explainer: "a bold line with a wide, bright glow",
          config: BeamConfiguration(shape: .rounded(14),
                                    colors: BeamPalette.neon,
                                    style: BeamStyle(lineWidth: 3, glowWidth: 18, glowOpacity: 0.5)),
          laps: 1),
    Scene(name: "emerald · rounded",
          explainer: "a single emerald hue on softer corners",
          config: BeamConfiguration(shape: .rounded(30),
                                    colors: BeamPalette.single(NSColor(calibratedRed: 0.2, green: 0.95, blue: 0.70, alpha: 1)),
                                    style: BeamStyle(lineWidth: 2, glowWidth: 12, glowOpacity: 0.35)),
          laps: 1),
]

// Draws a TV-style lower-third into the frame's bottom-left corner: the case
// name, then a short explainer that fades in over the first `revealFrames`
// frames of the scene (`reveal` is 0...1). Deterministic: no screen, only the
// system UI font.
func withCaption(_ image: CGImage, size: CGSize, name: String,
                 explainer: String, reveal: Double) -> CGImage? {
    let width = Int(size.width.rounded())
    let height = Int(size.height.rounded())
    guard let ctx = CGContext(data: nil, width: width, height: height,
                              bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        return nil
    }
    let rect = CGRect(origin: .zero, size: size)
    ctx.draw(image, in: rect)

    let nsContext = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsContext

    let nameAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold),
        .foregroundColor: NSColor(white: 0.92, alpha: 0.92),
    ]
    NSAttributedString(string: name, attributes: nameAttributes).draw(at: NSPoint(x: 18, y: 34))

    let revealAlpha = 0.68 * CGFloat(min(max(reveal, 0), 1))
    let explainerAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedSystemFont(ofSize: 10, weight: .regular),
        .foregroundColor: NSColor(white: 0.85, alpha: revealAlpha),
    ]
    NSAttributedString(string: explainer, attributes: explainerAttributes).draw(at: NSPoint(x: 18, y: 16))

    NSGraphicsContext.restoreGraphicsState()
    return ctx.makeImage()
}

// MARK: - Argument parsing

func parse(_ arguments: [String], _ key: String) -> String? {
    guard let index = arguments.firstIndex(of: key), index + 1 < arguments.count else { return nil }
    return arguments[index + 1]
}

func parseSize(_ text: String) -> CGSize {
    let parts = text.lowercased().split(separator: "x").compactMap { Double($0) }
    guard parts.count == 2 else { return CGSize(width: 420, height: 240) }
    return CGSize(width: parts[0], height: parts[1])
}

let arguments = CommandLine.arguments
if arguments.contains("--help") || arguments.count < 2 {
    print("""
    BeamBorderShowcase — render a multi-scene beam showcase to a frame directory.

    Usage:
      BeamBorderShowcase --outdir frames [--size 420x240] [--fps 20] [--scene-frames 40]

    Writes frame-0000.png ... frame-NNNN.png, one lap per scene (or `laps` laps),
    with each scene's name + short explainer baked into its frames. Encode with
    ffmpeg:
      ffmpeg -framerate 20 -i frames/frame-%04d.png -c:v libx264 -pix_fmt yuv420p -crf 18 out.mp4
    """)
    exit(arguments.contains("--help") ? 0 : 1)
}

guard let outDir = parse(arguments, "--outdir") else {
    print("error: --outdir is required")
    exit(1)
}
let size = parseSize(parse(arguments, "--size") ?? "420x240")
let fps = Int(parse(arguments, "--fps") ?? "20") ?? 20
let framesPerScene = Int(parse(arguments, "--scene-frames") ?? "40") ?? 40
let revealFrames = 8

try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

var frameNumber = 0
for scene in scenes {
    for index in 0..<framesPerScene {
        let raw = Double(index) * scene.laps / Double(framesPerScene)
        let progress = raw - raw.rounded(.down)
        let reveal = min(1.0, Double(index) / Double(revealFrames))
        guard let image = BeamSnapshot.image(size: size, progress: progress, configuration: scene.config),
              let framed = withCaption(image, size: size, name: scene.name,
                                       explainer: scene.explainer, reveal: reveal) else {
            print("failed to render \(scene.name) frame \(index)")
            exit(1)
        }
        let rep = NSBitmapImageRep(cgImage: framed)
        guard let data = rep.representation(using: .png, properties: [:]) else { exit(1) }
        let path = String(format: "%@/frame-%04d.png", outDir, frameNumber)
        try? data.write(to: URL(fileURLWithPath: path))
        frameNumber += 1
    }
    print("scene \"\(scene.name)\": \(framesPerScene) frames @ \(fps) fps (\(Double(framesPerScene) / Double(fps)) s)")
}

let total = Double(frameNumber) / Double(fps)
print("wrote \(frameNumber) frames (\(Int(size.width))x\(Int(size.height)), \(total) s) to \(outDir)")
