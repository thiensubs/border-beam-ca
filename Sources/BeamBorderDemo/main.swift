import AppKit
import BeamBorder

final class CardView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
                                xRadius: 18, yRadius: 18)
        NSColor(calibratedWhite: 0.10, alpha: 1).setFill()
        path.fill()
        NSColor(calibratedWhite: 1, alpha: 0.08).setStroke()
        path.lineWidth = 1
        path.stroke()
    }
}

final class DemoView: NSView {
    private let card = CardView()
    private let beam = BeamBorderView()
    private let title = NSTextField(labelWithString: "BeamBorder")
    private let subtitle = NSTextField(labelWithString: "Core Animation · zero dependencies · Metal-ready seam")
    private let stats = NSTextField(wrappingLabelWithString:
        "Requests 1,284   Latency 42 ms   GPU 38%\n\n"
        + "The beam is a state indicator, not decoration:\n"
        + "it runs while work is in flight and fades when it ends.")
    private let activeButton = NSButton(checkboxWithTitle: "Active", target: nil, action: nil)
    private let palettePopup = NSPopUpButton()
    private let shapePopup = NSPopUpButton()
    private let speedSlider = NSSlider(value: 1, minValue: 0.25, maxValue: 3, target: nil, action: nil)
    private let speedLabel = NSTextField(labelWithString: "1.00×")

    private let palettes: [(String, [NSColor])] = [
        ("Neon", BeamPalette.neon),
        ("Aurora", BeamPalette.aurora),
        ("Sunset", BeamPalette.sunset),
        ("Mono", BeamPalette.single(.white)),
    ]

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor(calibratedWhite: 0.06, alpha: 1).cgColor

        addSubview(card)
        card.addSubview(title)
        card.addSubview(subtitle)
        card.addSubview(stats)
        addSubview(beam)

        title.font = .systemFont(ofSize: 28, weight: .semibold)
        title.textColor = .white
        subtitle.font = .systemFont(ofSize: 13)
        subtitle.textColor = .secondaryLabelColor
        stats.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        stats.textColor = .secondaryLabelColor

        activeButton.state = .on
        activeButton.target = self
        activeButton.action = #selector(toggleActive)
        addSubview(activeButton)

        palettePopup.addItems(withTitles: palettes.map(\.0))
        palettePopup.target = self
        palettePopup.action = #selector(paletteChanged)
        addSubview(palettePopup)

        shapePopup.addItems(withTitles: ["Rounded 18", "Rounded 8", "Capsule"])
        shapePopup.target = self
        shapePopup.action = #selector(shapeChanged)
        addSubview(shapePopup)

        speedSlider.isContinuous = true
        speedSlider.target = self
        speedSlider.action = #selector(speedChanged)
        addSubview(speedSlider)

        speedLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        speedLabel.textColor = .secondaryLabelColor
        addSubview(speedLabel)

        beam.configuration = BeamConfiguration(shape: .rounded(18), colors: BeamPalette.neon)
        beam.isActive = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        let inset: CGFloat = 40
        let cardHeight = min(300, bounds.height * 0.62)
        card.frame = NSRect(x: inset, y: bounds.height - cardHeight - 30,
                            width: bounds.width - inset * 2, height: cardHeight)
        beam.frame = card.frame

        title.frame = NSRect(x: 24, y: cardHeight - 58, width: card.bounds.width - 48, height: 36)
        subtitle.frame = NSRect(x: 24, y: cardHeight - 86, width: card.bounds.width - 48, height: 20)
        stats.frame = NSRect(x: 24, y: 28, width: card.bounds.width - 48, height: 120)

        let controlsY: CGFloat = 46
        activeButton.frame = NSRect(x: inset, y: controlsY, width: 90, height: 24)
        palettePopup.frame = NSRect(x: inset + 110, y: controlsY - 2, width: 120, height: 26)
        shapePopup.frame = NSRect(x: inset + 245, y: controlsY - 2, width: 130, height: 26)
        speedSlider.frame = NSRect(x: inset + 400, y: controlsY, width: 160, height: 24)
        speedLabel.frame = NSRect(x: inset + 570, y: controlsY + 2, width: 70, height: 20)
    }

    @objc private func toggleActive() {
        beam.isActive = activeButton.state == .on
    }

    @objc private func paletteChanged() {
        let index = palettePopup.indexOfSelectedItem
        guard index >= 0, index < palettes.count else { return }
        beam.configuration.colors = palettes[index].1
    }

    @objc private func shapeChanged() {
        switch shapePopup.indexOfSelectedItem {
        case 1: beam.configuration.shape = .rounded(8)
        case 2: beam.configuration.shape = .capsule
        default: beam.configuration.shape = .rounded(18)
        }
    }

    @objc private func speedChanged() {
        beam.speed = speedSlider.doubleValue
        speedLabel.stringValue = String(format: "%.2f×", beam.speed)
    }
}

final class DemoController: NSObject, NSApplicationDelegate {
    private var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = NSSize(width: 720, height: 520)
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "BeamBorder Demo"
        window.contentView = DemoView(frame: NSRect(origin: .zero, size: size))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let controller = DemoController()
app.delegate = controller
app.run()
