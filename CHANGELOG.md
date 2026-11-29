# Changelog

## 0.1.0 — 2026-11-28

- Initial release: `BeamBorderView`, `CoreAnimationBeamRenderer`, and the
  `BeamRendering` seam for a future Metal renderer.
- Shapes: rounded, capsule, circle. Palettes: neon, aurora, sunset, single color.
- State-driven `isActive` with fade, `speed` control, Reduce Motion still frame,
  and rotation paused while the window is occluded.
- Observer registrations are removed from the center that issued them, so
  repeated create/destroy cycles do not accumulate registrations.
- Demo app, self-test, and a memory benchmark with measured numbers.
