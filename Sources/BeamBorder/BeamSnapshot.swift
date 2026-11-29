import AppKit

/// Renders the beam into a bitmap, deterministically, without a window or a
/// running animation. This is what a `BeamBorderGif` frame is made from, and it
/// uses the same geometry, gradient stops and shapes as the Core Animation
/// renderer, so a still frame here is the same beam on screen.
///
/// The conic gradient is drawn by hand as thin angular sectors, clipped to the
/// shape's stroked border. That keeps the output pixel-deterministic, free of
/// screen-capture permissions, and working on every macOS the package supports
/// (the Core Graphics conic primitive is macOS 14+ only).
public enum BeamSnapshot {

    /// A frame of the beam at a given lap progress (0...1), on a dark card.
    public static func image(size: CGSize,
                             progress: Double,
                             configuration: BeamConfiguration = BeamConfiguration()) -> CGImage? {
        let width = Int(size.width.rounded())
        let height = Int(size.height.rounded())
        guard width > 1, height > 1,
              let ctx = CGContext(data: nil, width: width, height: height,
                                  bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return nil
        }

        let rect = CGRect(origin: .zero, size: size)
        drawCard(ctx, rect: rect)

        // The beam sits on the card's edge, inset so the stroke is centred on it.
        let inset = configuration.style.lineWidth / 2
        let borderRect = rect.insetBy(dx: inset + 1, dy: inset + 1)
        let path = configuration.shape.path(in: borderRect)

        guard let stops = makeStops(configuration) else { return nil }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let head = BeamGeometry.point(at: progress)
        let angle = atan2(head.y - 0.5, head.x - 0.5)
        let radius = max(size.width, size.height)

        // Glow first (wider, dimmer), then the crisp line on top.
        ctx.saveGState()
        ctx.setAlpha(CGFloat(configuration.style.glowOpacity))
        drawConic(ctx, stops: stops, center: center, angle: angle, radius: radius,
                  path: path, width: configuration.style.lineWidth + configuration.style.glowWidth)
        ctx.restoreGState()
        drawConic(ctx, stops: stops, center: center, angle: angle, radius: radius,
                  path: path, width: configuration.style.lineWidth)

        return ctx.makeImage()
    }

    private static func drawCard(_ ctx: CGContext, rect: CGRect) {
        // Background and a slightly lighter card, so the beam reads as a border.
        ctx.setFillColor(CGColor(gray: 0.05, alpha: 1))
        ctx.fill(rect)
        let card = rect.insetBy(dx: 12, dy: 12)
        let cardPath = CGPath(roundedRect: card, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.setFillColor(CGColor(gray: 0.12, alpha: 1))
        ctx.addPath(cardPath)
        ctx.fillPath()
    }

    // MARK: - Gradient

    private struct Stop {
        let r, g, b, a: CGFloat
        let location: CGFloat
    }

    private static func makeStops(_ configuration: BeamConfiguration) -> [Stop]? {
        let stops = BeamGradient.stops(for: configuration.colors)
        var result: [Stop] = []
        result.reserveCapacity(stops.colors.count)
        for (index, color) in stops.colors.enumerated() {
            guard let rgb = color.converted(to: CGColorSpaceCreateDeviceRGB(), intent: .defaultIntent, options: nil),
                  rgb.numberOfComponents == 4, let components = rgb.components else { return nil }
            result.append(Stop(r: components[0], g: components[1],
                               b: components[2], a: components[3],
                               location: CGFloat(stops.locations[index].doubleValue)))
        }
        return result
    }

    private static func color(at location: CGFloat, in stops: [Stop]) -> CGColor {
        var location = location
        if location < 0 { location = 0 }
        if location > 1 { location = 1 }
        guard stops.count > 1 else {
            return CGColor(red: stops[0].r, green: stops[0].g, blue: stops[0].b, alpha: stops[0].a)
        }
        var index = 0
        while index < stops.count - 2 && stops[index + 1].location < location { index += 1 }
        let a = stops[index]
        let b = stops[index + 1]
        let span = max(b.location - a.location, 0.0001)
        let t = min(max((location - a.location) / span, 0), 1)
        return CGColor(red: a.r + (b.r - a.r) * t, green: a.g + (b.g - a.g) * t,
                       blue: a.b + (b.b - a.b) * t, alpha: a.a + (b.a - a.a) * t)
    }

    /// Draws the conic gradient clipped to the stroked border path, as thin
    /// angular sectors from the centre. `angle` is the zero location (the head);
    /// the sweep goes clockwise to match the Core Animation renderer.
    private static func drawConic(_ ctx: CGContext, stops: [Stop],
                                  center: CGPoint, angle: CGFloat, radius: CGFloat,
                                  path: CGPath, width: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()

        let sectors = 720
        for index in 0..<sectors {
            let fraction = CGFloat(index) / CGFloat(sectors)
            let a0 = angle - fraction * 2 * .pi
            let a1 = angle - (CGFloat(index) + 1) / CGFloat(sectors) * 2 * .pi
            ctx.setFillColor(color(at: fraction, in: stops))
            ctx.move(to: center)
            ctx.addLine(to: CGPoint(x: center.x + radius * cos(a0), y: center.y + radius * sin(a0)))
            ctx.addLine(to: CGPoint(x: center.x + radius * cos(a1), y: center.y + radius * sin(a1)))
            ctx.closePath()
            ctx.fillPath()
        }
        ctx.restoreGState()
    }
}
