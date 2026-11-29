import AppKit

public enum BeamShape {
    case rounded(CGFloat)
    case capsule
    case circle

    public func path(in rect: CGRect) -> CGPath {
        switch self {
        case .rounded(let radius):
            return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius,
                          transform: nil)
        case .capsule:
            return CGPath(roundedRect: rect, cornerWidth: rect.height / 2,
                          cornerHeight: rect.height / 2, transform: nil)
        case .circle:
            return CGPath(ellipseIn: rect, transform: nil)
        }
    }
}

public enum BeamDirection {
    case leftToRight
    case rightToLeft
}

public struct BeamTiming {
    public var rotateDuration: CFTimeInterval
    public var fade: CFTimeInterval

    public init(rotateDuration: CFTimeInterval = 2.4, fade: CFTimeInterval = 0.6) {
        self.rotateDuration = rotateDuration
        self.fade = fade
    }
}

public struct BeamStyle {
    public var lineWidth: CGFloat
    public var glowWidth: CGFloat
    public var glowOpacity: Float

    public init(lineWidth: CGFloat = 1.5, glowWidth: CGFloat = 7, glowOpacity: Float = 0.28) {
        self.lineWidth = lineWidth
        self.glowWidth = glowWidth
        self.glowOpacity = glowOpacity
    }
}

public enum BeamPalette {
    public static let neon: [NSColor] = [
        NSColor(calibratedRed: 0.10, green: 0.90, blue: 1.00, alpha: 1),
        NSColor(calibratedRed: 0.30, green: 0.45, blue: 1.00, alpha: 1),
        NSColor(calibratedRed: 0.65, green: 0.35, blue: 1.00, alpha: 1),
        NSColor(calibratedRed: 1.00, green: 0.35, blue: 0.85, alpha: 1),
    ]

    public static let aurora: [NSColor] = [
        NSColor(calibratedRed: 0.40, green: 1.00, blue: 0.75, alpha: 1),
        NSColor(calibratedRed: 0.30, green: 0.80, blue: 1.00, alpha: 1),
        NSColor(calibratedRed: 0.35, green: 0.45, blue: 1.00, alpha: 1),
        NSColor(calibratedRed: 0.75, green: 0.55, blue: 1.00, alpha: 1),
    ]

    public static let sunset: [NSColor] = [
        NSColor(calibratedRed: 1.00, green: 0.82, blue: 0.35, alpha: 1),
        NSColor(calibratedRed: 1.00, green: 0.55, blue: 0.35, alpha: 1),
        NSColor(calibratedRed: 0.95, green: 0.35, blue: 0.45, alpha: 1),
        NSColor(calibratedRed: 0.60, green: 0.30, blue: 0.80, alpha: 1),
    ]

    public static func single(_ color: NSColor) -> [NSColor] { [color] }
}

public struct BeamConfiguration {
    public var shape: BeamShape
    public var colors: [NSColor]
    public var direction: BeamDirection
    public var timing: BeamTiming
    public var style: BeamStyle

    public init(shape: BeamShape = .rounded(18),
                colors: [NSColor] = BeamPalette.neon,
                direction: BeamDirection = .leftToRight,
                timing: BeamTiming = BeamTiming(),
                style: BeamStyle = BeamStyle()) {
        self.shape = shape
        self.colors = colors
        self.direction = direction
        self.timing = timing
        self.style = style
    }
}
