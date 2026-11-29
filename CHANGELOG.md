# Changelog

## 0.1.2 — 2026-11-29

- README: GitHub does not render `<video>` in Markdown (verified: both an
  absolute tgcloud `src` and a repo-relative `assets/…` `src` are sanitized to
  an empty paragraph). The in-README animation is now the committed
  `beam-demo.gif` via `<img>`, with the full showcase video one click away on
  the tgcloud hub.

## 0.1.1 — 2026-11-29

- README: video now served from the tgcloud hub (same showcase, byte-identical),
  content tightened to ~70 lines.
- CI: actions bumped to Node 24 (`checkout@v7`, `action-gh-release@v3`).

## 0.1.0 — 2026-11-28

- Initial release: `BeamBorderView`, `CoreAnimationBeamRenderer`, and the
  `BeamRendering` seam for a future Metal renderer.
- Shapes: rounded, capsule, circle. Palettes: neon, aurora, sunset, single color.
- State-driven `isActive` with fade, `speed` control, Reduce Motion still frame,
  and rotation paused while the window is occluded.
- Observer registrations are removed from the center that issued them, so
  repeated create/destroy cycles do not accumulate registrations.
- Demo app, self-test, and a memory benchmark with measured numbers.
