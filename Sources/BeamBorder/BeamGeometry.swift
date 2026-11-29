import AppKit

/// Shared geometry for renderers: a point on the unit circle.
public enum BeamGeometry {
    /// 0 is the top, 0.25 the right, 0.5 the bottom, 0.75 the left.
    public static func point(at progress: Double) -> CGPoint {
        let angle = progress * 2 * .pi - .pi / 2
        return CGPoint(x: 0.5 + 0.5 * cos(angle), y: 0.5 + 0.5 * sin(angle))
    }
}

/// The gradient stops the default renderer uses. Exposed so a custom renderer
/// (Metal) can share the exact same look.
public enum BeamGradient {
    /// The clear arc before the tail. Without it the tail starts at the seam
    /// and the ring reads as a full gradient instead of a beam with a gap.
    public static let plateau = 0.35
    public static let headStart = 0.72
    public static let headEnd = 0.92

    public struct Stops {
        public let colors: [CGColor]
        public let locations: [NSNumber]

        public init(colors: [CGColor], locations: [NSNumber]) {
            self.colors = colors
            self.locations = locations
        }
    }

    public static func stops(for palette: [NSColor]) -> Stops {
        let colors = palette.isEmpty ? [NSColor.white] : palette
        var cg: [CGColor] = [NSColor.clear.cgColor, NSColor.clear.cgColor]
        var locations: [NSNumber] = [0, NSNumber(value: plateau)]
        for (index, color) in colors.enumerated() {
            cg.append(color.cgColor)
            let t = colors.count == 1
                ? headStart
                : headStart + (headEnd - headStart) * Double(index) / Double(colors.count - 1)
            locations.append(NSNumber(value: t))
        }
        cg.append(NSColor.clear.cgColor)
        locations.append(1)
        return Stops(colors: cg, locations: locations)
    }
}
