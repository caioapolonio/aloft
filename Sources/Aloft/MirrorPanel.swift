import AppKit
import AVFoundation

protocol MirrorPanelDelegate: AnyObject {
    func mirrorPanelDidClickBody(_ panel: MirrorPanel)
    func mirrorPanelDidRequestClose(_ panel: MirrorPanel)
    func mirrorPanel(_ panel: MirrorPanel, didChangeOpacity value: Double)
    func mirrorPanel(_ panel: MirrorPanel, didSetClickThrough enabled: Bool)
    func mirrorPanelUserDidMove(_ panel: MirrorPanel)
}

/// The floating window that shows the live mirror. It is our own window, so we
/// are allowed to set `.floating` level and join every Space — which is how the
/// "always on top" effect is achieved without touching the real window.
final class MirrorPanel: NSPanel {

    weak var mirrorDelegate: MirrorPanelDelegate?
    private let root: RootView

    var displayLayer: AVSampleBufferDisplayLayer { root.mirror.displayLayer }
    private(set) var isClickThrough = false

    init(title: String, contentRect: NSRect) {
        root = RootView(title: title)
        super.init(contentRect: contentRect,
                   styleMask: [.borderless, .nonactivatingPanel, .resizable, .fullSizeContentView],
                   backing: .buffered, defer: false)

        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isMovableByWindowBackground = false
        hidesOnDeactivate = false
        contentAspectRatio = contentRect.size
        minSize = NSSize(width: 120, height: 90)

        contentView = root
        root.mirror.onClickBody = { [weak self] in
            guard let self = self else { return }
            self.mirrorDelegate?.mirrorPanelDidClickBody(self)
        }
        root.strip.onOpacity = { [weak self] value in
            guard let self = self else { return }
            self.alphaValue = CGFloat(value)
            self.mirrorDelegate?.mirrorPanel(self, didChangeOpacity: value)
        }
        root.strip.onToggleClickThrough = { [weak self] in
            guard let self = self else { return }
            self.setClickThrough(!self.isClickThrough)
        }
        root.strip.onClose = { [weak self] in
            guard let self = self else { return }
            self.mirrorDelegate?.mirrorPanelDidRequestClose(self)
        }
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    func setClickThrough(_ enabled: Bool) {
        isClickThrough = enabled
        ignoresMouseEvents = enabled
        root.strip.setClickThroughState(enabled)
        mirrorDelegate?.mirrorPanel(self, didSetClickThrough: enabled)
    }

    func setOpacity(_ value: Double) {
        alphaValue = CGFloat(value)
        root.strip.setOpacity(value)
    }

    /// Called by the owner when it programmatically repositions the panel to
    /// follow the source window, so `windowDidMove` can tell user drags apart
    /// from automatic follow updates.
    var isProgrammaticMove = false

    func setSourceAspect(_ size: NSSize) {
        contentAspectRatio = size
    }
}

// MARK: - Views

/// Rounded container that stacks the mirror and the hover control strip and
/// drives show/hide of the strip via a tracking area.
private final class RootView: NSView {
    let mirror = MirrorView()
    let strip: ControlStrip
    private var tracking: NSTrackingArea?

    init(title: String) {
        strip = ControlStrip(title: title)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor.black.cgColor
        addSubview(mirror)
        addSubview(strip)
        strip.alphaValue = 0
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        mirror.frame = bounds
        let stripHeight: CGFloat = 30
        strip.frame = NSRect(x: 0, y: bounds.height - stripHeight, width: bounds.width, height: stripHeight)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds,
                               options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                               owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) { fade(strip, to: 1) }
    override func mouseExited(with event: NSEvent) { fade(strip, to: 0) }

    private func fade(_ view: NSView, to alpha: CGFloat) {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            view.animator().alphaValue = alpha
        }
    }
}

/// Layer-backed view whose backing layer *is* the AVSampleBufferDisplayLayer.
final class MirrorView: NSView {
    let displayLayer = AVSampleBufferDisplayLayer()
    var onClickBody: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        displayLayer.videoGravity = .resize
        displayLayer.backgroundColor = NSColor.black.cgColor
    }
    required init?(coder: NSCoder) { fatalError() }

    override func makeBackingLayer() -> CALayer { displayLayer }
    override var mouseDownCanMoveWindow: Bool { false }
    override func mouseDown(with event: NSEvent) { onClickBody?() }
}

/// Translucent top bar with title, opacity slider, click-through and close.
/// Dragging anywhere on the strip moves the panel.
private final class ControlStrip: NSView {
    var onOpacity: ((Double) -> Void)?
    var onToggleClickThrough: (() -> Void)?
    var onClose: (() -> Void)?

    private let titleLabel = NSTextField(labelWithString: "")
    private let slider = NSSlider()
    private let clickThroughButton = NSButton()
    private let closeButton = NSButton()

    init(title: String) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor

        titleLabel.stringValue = title
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 11, weight: .medium)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 1
        addSubview(titleLabel)

        slider.minValue = 0.2
        slider.maxValue = 1.0
        slider.doubleValue = 1.0
        slider.target = self
        slider.action = #selector(sliderChanged)
        slider.controlSize = .small
        addSubview(slider)

        configure(clickThroughButton, symbol: "cursorarrow.slash", tooltip: "Click‑through", action: #selector(clickThroughTapped))
        clickThroughButton.setButtonType(.pushOnPushOff)
        addSubview(clickThroughButton)

        configure(closeButton, symbol: "xmark", tooltip: "Desfixar", action: #selector(closeTapped))
        addSubview(closeButton)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var mouseDownCanMoveWindow: Bool { true }

    private func configure(_ button: NSButton, symbol: String, tooltip: String, action: Selector) {
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: tooltip)
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.contentTintColor = .white
        button.imageScaling = .scaleProportionallyDown
        button.toolTip = tooltip
        button.target = self
        button.action = action
    }

    override func layout() {
        super.layout()
        let h = bounds.height
        let pad: CGFloat = 8
        let btn: CGFloat = 20
        closeButton.frame = NSRect(x: bounds.width - pad - btn, y: (h - btn) / 2, width: btn, height: btn)
        clickThroughButton.frame = NSRect(x: closeButton.frame.minX - 4 - btn, y: (h - btn) / 2, width: btn, height: btn)
        let sliderWidth: CGFloat = 70
        slider.frame = NSRect(x: clickThroughButton.frame.minX - 8 - sliderWidth, y: (h - 16) / 2, width: sliderWidth, height: 16)
        let titleWidth = max(0, slider.frame.minX - pad - 6)
        titleLabel.frame = NSRect(x: pad, y: (h - 16) / 2, width: titleWidth, height: 16)
    }

    @objc private func sliderChanged() { onOpacity?(slider.doubleValue) }
    @objc private func clickThroughTapped() { onToggleClickThrough?() }
    @objc private func closeTapped() { onClose?() }

    func setOpacity(_ value: Double) { slider.doubleValue = value }
    func setClickThroughState(_ enabled: Bool) { clickThroughButton.state = enabled ? .on : .off }
}
