# Changelog

## 0.1.2 — 2026-11-29

- README: the video must be a repo asset to render on GitHub (a cross-origin
  tgcloud `<video>` is sanitized out), so the showcase mp4 is served from
  `assets/` again; a link to the tgcloud hub copy is kept next to it.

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
