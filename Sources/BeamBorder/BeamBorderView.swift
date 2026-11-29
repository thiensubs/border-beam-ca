import AppKit

/// A click-through view that draws an animated border beam around its bounds.
///
/// Put it on top of the view that owns the card, pin its frame to that view,
/// and drive `isActive` from a real state. The view owns layout, lifecycle and
/// accessibility; the renderer owns the pixels.
public final class BeamBorderView: NSView {
    private let renderer: BeamRendering
    private var mounted = false

    /// The beam's look. Mutating any field re-applies it immediately.
    public var configuration: BeamConfiguration {
        didSet { renderer.update(configuration: configuration) }
    }

    /// Drive this from a real state (a generation, a request in flight).
    /// The beam fades in and out; it never runs as permanent decoration.
    public var isActive: Bool = false {
        didSet { renderer.setActive(isActive) }
    }

    /// 1 is the configured speed; 2 is twice as fast.
    public var speed: Double = 1 {
        didSet { renderer.setSpeed(speed) }
    }

    public init(renderer: BeamRendering = CoreAnimationBeamRenderer(),
                configuration: BeamConfiguration = BeamConfiguration()) {
        self.renderer = renderer
        self.configuration = configuration
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = false
    }

    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// The beam is decoration: a click belongs to the card underneath.
    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    public override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        guard superview != nil else { return }
        wantsLayer = true
        mountIfNeeded()
    }

    public override func layout() {
        super.layout()
        mountIfNeeded()
        renderer.update(configuration: configuration)
    }

    private func mountIfNeeded() {
        guard !mounted, layer != nil else { return }
        mounted = true
        renderer.mount(in: self, configuration: configuration)
        renderer.setSpeed(speed)
        renderer.setActive(isActive)
    }
}
