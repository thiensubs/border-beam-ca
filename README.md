# BeamBorder

A little light that runs round the edge of a box, to say **this is working**.

One `NSView`. No Metal, no per-frame drawing — Core Animation runs the walk.

<video src="https://app8601830087.tgcloud.ai/s/beam-showcase@1.0.0.mp4" controls width="420" poster="assets/beam-demo.gif"></video>

## The light, in kid words

Imagine a tiny light-bug with a flashlight, walking the edge of a picture frame.
That's the whole thing.

- **The bug** is the bright head. It walks top, right, bottom, left, then back —
  like a clock (12, 3, 6, 9).
- **The tail** is the light it leaves behind: bright right behind, dimmer further
  back, like a comet.
- **The gap** is the empty part in front. You can always see where it's going.
- **The frame** can be rounded, a pill, or a circle. The bug never crosses the
  middle.
- **Faster / slower / backwards** is one number: how fast, and which way.
- **The glow** is the soft halo, like a flashlight in a dark room.

One bug, one frame, one walk.

## What it gives you

- One `NSView` to add, one `isActive` flag to drive.
- Any rounded shape: `rounded(r)`, `capsule`, `circle`.
- Any palette, direction, speed, timing, intensity.
- Reduce Motion aware, pauses when hidden, fades in and out.

## Install

```swift
.package(url: "https://github.com/thiensubs/border-beam-ca", from: "0.1.0")
```

Add `BeamBorder` to your target, then `import BeamBorder`.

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

Put the beam **above** the card (a sibling, not a subview that gets rebuilt), and
pin its frame in `layout()`:

```swift
override func layout() {
    super.layout()
    beam.frame = card.frame
}
```

## Make the video and gif

```bash
swift run BeamBorderDemo                              # a live window
swift run BeamBorderGif --out assets/beam-demo.gif --frames 24 --ms 100
swift run BeamBorderShowcase --outdir frames --size 420x240 --fps 20 --scene-frames 40
ffmpeg -framerate 20 -i frames/frame-%03d.png -c:v libx264 -pix_fmt yuv420p -crf 20 \
       -movflags +faststart assets/beam-showcase.mp4
```

`assets/` carries the GIF (89 KB) and the mp4/webm for a player that wants real
video: `beam-demo.mp4` (13 KB), `beam-demo.webm` (12 KB), `beam-showcase.mp4`
(130 KB), `beam-showcase.webm` (90 KB).

## Checks

```bash
swift run BeamBorderSelfTest
```

Runs with the Command Line Tools — no Xcode, no XCTest. 23 checks: path bounds,
the gradient's order and transparent ends, the cardinal points, configuration
defaults, click-through and active.

## For grown-ups

- AppKit only, macOS 12+. Not SwiftUI without an `NSViewRepresentable`.
- No per-frame drawing: Core Animation composites a few layers. CPU stays flat
  with ten beams; each beam is 5 layers, ~0.1 MB, and `leaks` reports 0.
- `BeamRendering` seam so a Metal renderer can replace the glow later.
- MIT. See [LICENSE](LICENSE).
