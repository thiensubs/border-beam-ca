import AppKit

/// The default renderer: a conic gradient rotated around a masked stroke,
/// with a wider, dimmer copy for the glow. The whole effect is a handful of
/// GPU-composited layers — no per-frame redraw, no blur.
public final class CoreAnimationBeamRenderer: BeamRendering {
    private weak var host: NSView?
    private let container = CALayer()
    private let glow = CAGradientLayer()
    private let crisp = CAGradientLayer()
    private let glowMask = CAShapeLayer()
    private let crispMask = CAShapeLayer()
    private var configuration = BeamConfiguration()
    private var logicalActive = false
    private var speed: Double = 1
    private var reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

    /// An observer belongs to the center that registered it. Removing it from
    /// a different center silently does nothing, which leaks the block for the
    /// lifetime of the process — one per renderer, unbounded.
    private struct Observation {
        let center: NotificationCenter
        let handle: NSObjectProtocol
    }
    private var observations: [Observation] = []
    private var mounted = false

    private static let rotateKey = "beam.rotate"
    private static let fadeKey = "beam.fade"

    public init() {}

    public func mount(in host: NSView, configuration: BeamConfiguration) {
        guard !mounted else { return }
        mounted = true
        self.host = host
        host.wantsLayer = true
        guard let root = host.layer else { return }

        container.frame = host.bounds
        container.masksToBounds = false
        container.opacity = 0
        root.addSublayer(container)

        for (layer, mask) in [(glow, glowMask), (crisp, crispMask)] {
            layer.type = .conic
            layer.startPoint = CGPoint(x: 0.5, y: 0.5)
            layer.endPoint = CGPoint(x: 0.5, y: 0)
            layer.frame = host.bounds
            mask.fillColor = nil
            mask.strokeColor = NSColor.white.cgColor
            mask.lineCap = .round
            mask.lineJoin = .round
            mask.frame = host.bounds
            layer.mask = mask
            container.addSublayer(layer)
        }

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        observations.append(Observation(
            center: workspaceCenter,
            handle: workspaceCenter.addObserver(
                forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                object: nil, queue: .main) { [weak self] _ in
                    guard let self else { return }
                    self.reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                    self.applyAnimation()
                }))

        let center = NotificationCenter.default
        observations.append(Observation(
            center: center,
            handle: center.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification,
                object: nil, queue: .main) { [weak self] _ in
                    self?.applyAnimation()
                }))
        observations.append(Observation(
            center: center,
            handle: center.addObserver(
                forName: NSApplication.didHideNotification,
                object: nil, queue: .main) { [weak self] _ in
                    self?.applyAnimation()
                }))
        observations.append(Observation(
            center: center,
            handle: center.addObserver(
                forName: NSApplication.didUnhideNotification,
                object: nil, queue: .main) { [weak self] _ in
                    self?.applyAnimation()
                }))

        apply(configuration)
    }

    public func update(configuration: BeamConfiguration) {
        apply(configuration)
    }

    public func setActive(_ active: Bool) {
        logicalActive = active
        applyAnimation()
    }

    public func setSpeed(_ value: Double) {
        speed = max(0.1, value)
        restartRotation()
    }

    deinit {
        for observation in observations {
            observation.center.removeObserver(observation.handle)
        }
    }

    private func apply(_ newConfiguration: BeamConfiguration) {
        configuration = newConfiguration
        guard let host else { return }
        let bounds = host.bounds
        guard bounds.width > 1, bounds.height > 1 else { return }

        container.frame = bounds
        let inset = newConfiguration.style.lineWidth / 2
        let path = newConfiguration.shape.path(in: bounds.insetBy(dx: inset, dy: inset))

        crispMask.frame = bounds
        crispMask.path = path
        crispMask.lineWidth = newConfiguration.style.lineWidth
        glowMask.frame = bounds
        glowMask.path = path
        glowMask.lineWidth = newConfiguration.style.lineWidth + newConfiguration.style.glowWidth

        let stops = BeamGradient.stops(for: newConfiguration.colors)
        for layer in [crisp, glow] {
            layer.frame = bounds
            layer.colors = stops.colors
            layer.locations = stops.locations
        }
        glow.opacity = newConfiguration.style.glowOpacity
        crisp.opacity = 1

        if crisp.animation(forKey: Self.rotateKey) == nil {
            let point = BeamGeometry.point(at: 0.25)
            crisp.endPoint = point
            glow.endPoint = point
        }
        applyAnimation()
    }

    private var windowVisible: Bool {
        guard let window = host?.window else { return false }
        return window.isVisible && window.occlusionState.contains(.visible)
    }

    private func applyAnimation() {
        guard host != nil else { return }
        let shouldRotate = logicalActive && windowVisible && !reduceMotion

        if shouldRotate {
            if crisp.animation(forKey: Self.rotateKey) == nil {
                let animation = rotationAnimation()
                crisp.add(animation, forKey: Self.rotateKey)
                glow.add(animation, forKey: Self.rotateKey)
            }
            fade(to: 1)
            return
        }

        crisp.removeAnimation(forKey: Self.rotateKey)
        glow.removeAnimation(forKey: Self.rotateKey)

        if logicalActive && reduceMotion {
            let point = BeamGeometry.point(at: 0.25)
            crisp.endPoint = point
            glow.endPoint = point
            fade(to: 1)
        } else if logicalActive {
            // Visible but occluded (or no window): hold a still frame so the
            // beam is there the instant the panel returns.
            fade(to: 1)
        } else {
            fade(to: 0)
        }
    }

    private func restartRotation() {
        crisp.removeAnimation(forKey: Self.rotateKey)
        glow.removeAnimation(forKey: Self.rotateKey)
        applyAnimation()
    }

    private func rotationAnimation() -> CAKeyframeAnimation {
        let steps = 72
        var values: [CGPoint] = []
        values.reserveCapacity(steps + 1)
        for index in 0...steps {
            var t = Double(index) / Double(steps)
            if configuration.direction == .rightToLeft { t = 1 - t }
            values.append(BeamGeometry.point(at: t))
        }
        let animation = CAKeyframeAnimation(keyPath: "endPoint")
        animation.values = values
        animation.calculationMode = .linear
        animation.duration = configuration.timing.rotateDuration / speed
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        return animation
    }

    private func fade(to value: Float) {
        let current = container.presentation()?.opacity ?? container.opacity
        guard abs(current - value) > 0.01 else {
            container.opacity = value
            return
        }
        let animation = CABasicAnimation(keyPath: "opacity")
        animation.fromValue = current
        animation.toValue = value
        animation.duration = configuration.timing.fade
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        container.opacity = value
        container.add(animation, forKey: Self.fadeKey)
    }
}
