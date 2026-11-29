import AppKit

/// The seam a custom renderer plugs into. The view owns geometry, lifecycle
/// and accessibility; a renderer owns the pixels. `CoreAnimationBeamRenderer`
/// is the default; a Metal renderer can implement this protocol and be passed
/// to `BeamBorderView(renderer:)` without touching callers.
public protocol BeamRendering: AnyObject {
    func mount(in host: NSView, configuration: BeamConfiguration)
    func update(configuration: BeamConfiguration)
    func setActive(_ active: Bool)
    func setSpeed(_ speed: Double)
}
