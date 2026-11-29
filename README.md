# BeamBorder

A little light that runs round the edge of a box, to say **this is working**.

One `NSView`. No Metal, no per-frame drawing — Core Animation runs the walk.

<video src="assets/beam-showcase.mp4" controls width="420" poster="assets/beam-demo.gif"></video>

[Watch the same video on the tgcloud hub](https://app8601830087.tgcloud.ai/s/video-demo.html).

## The light, in kid words

A tiny light-bug walks the edge of a picture frame. That's it.

- **The bug** is the bright head. It walks top, right, bottom, left, then back.
- **The tail** is the light it leaves behind — bright near, dim far, like a comet.
- **The gap** is the empty part in front, so you see where it's going.
- **The frame** can be rounded, a pill, or a circle.
- **Speed and direction** is one number: how fast, and which way.
- **The glow** is the soft halo, like a flashlight in a dark room.

## What you get

- One `NSView`, one `isActive` flag.
- Any shape, palette, direction, speed, timing, intensity.
- Reduce Motion aware, pauses when hidden, fades in and out.

## Install

```swift
.package(url: "https://github.com/thiensubs/border-beam-ca", from: "0.1.1")
```

## Quick start

```swift
import BeamBorder

let beam = BeamBorderView()
beam.frame = card.bounds
beam.configuration.shape = .rounded(18)
beam.configuration.colors = BeamPalette.neon
card.addSubview(beam)
beam.isActive = true      // true while the job runs
```

The view is click-through (`hitTest` returns `nil`), so it never steals a press.

## API

| Member | What it does |
| --- | --- |
| `BeamBorderView(renderer:configuration:)` | The view. Defaults to `CoreAnimationBeamRenderer()` and `BeamConfiguration()`. |
| `configuration` | `shape`, `colors`, `direction`, `timing`, `style`. Mutating a field applies it immediately. |
| `isActive` | Fades in/out and starts/stops the walk. |
| `speed` | `1` is the configured speed, `2` is twice as fast. |
| `BeamPalette` | `neon`, `aurora`, `sunset`, `single(_:)`. Or any `[NSColor]`. |
| `BeamShape` | `.rounded(CGFloat)`, `.capsule`, `.circle`. |
| `BeamTiming` | `rotateDuration` (default 2.4 s), `fade` (0.6 s). |
| `BeamStyle` | `lineWidth` (1.5), `glowWidth` (7), `glowOpacity` (0.28). |

Put the beam **above** the card (a sibling), and pin its frame in `layout()`.

## Verify

```bash
swift run BeamBorderSelfTest
```

23 checks, no Xcode, no XCTest. Media lives in `assets/`; rebuild it with
`swift run BeamBorderGif` and `swift run BeamBorderShowcase`.

## For grown-ups

- AppKit only, macOS 12+. Not SwiftUI without an `NSViewRepresentable`.
- Core Animation composites a few layers — no per-frame drawing. CPU stays flat
  with ten beams (5 layers, ~0.1 MB each; `leaks` reports 0).
- `BeamRendering` seam so a Metal renderer can replace the glow later.
- MIT. See [LICENSE](LICENSE).
