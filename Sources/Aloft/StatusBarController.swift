import AppKit

/// The menu-bar presence: a pin icon whose menu is rebuilt on demand to reflect
/// current pins and permission state.
final class StatusBarController: NSObject, NSMenuDelegate {

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let manager = PinManager.shared

    override init() {
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        updateButton()
        manager.onChange = { [weak self] in self?.updateButton() }
    }

    private func updateButton() {
        guard let button = statusItem.button else { return }
        let image = NSImage(systemSymbolName: manager.hasPins ? "pin.fill" : "pin",
                            accessibilityDescription: "Aloft")
        image?.isTemplate = true
        button.image = image
        button.imagePosition = .imageLeading
        button.title = manager.hasPins ? " \(manager.pins.count)" : ""
    }

    // MARK: Menu construction

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        add(to: menu, title: "Fixar janela da frente  ⌥P", action: #selector(pinFrontmost))
        let unpin = add(to: menu, title: "Desfixar última  ⌥U", action: #selector(unpinLast))
        unpin.isEnabled = manager.hasPins

        if manager.hasPins {
            menu.addItem(.separator())
            let header = NSMenuItem(title: "Janelas fixadas", action: nil, keyEquivalent: "")
            header.isEnabled = false
            menu.addItem(header)
            for pin in manager.pins {
                menu.addItem(pinItem(for: pin))
            }
        }

        if !Permissions.hasScreenRecording || !Permissions.hasAccessibility {
            menu.addItem(.separator())
            if !Permissions.hasScreenRecording {
                add(to: menu, title: "⚠︎ Conceder Gravação de Tela…", action: #selector(grantScreen))
            }
            if !Permissions.hasAccessibility {
                add(to: menu, title: "⚠︎ Conceder Acessibilidade…", action: #selector(grantAccessibility))
            }
        }

        menu.addItem(.separator())
        add(to: menu, title: "Sair de Aloft", action: #selector(quit)).keyEquivalent = "q"
    }

    private func pinItem(for pin: PinnedWindow) -> NSMenuItem {
        let item = NSMenuItem(title: pin.appName, action: nil, keyEquivalent: "")
        let submenu = NSMenu()

        let opacityHeader = NSMenuItem(title: "Opacidade", action: nil, keyEquivalent: "")
        opacityHeader.isEnabled = false
        submenu.addItem(opacityHeader)
        for percent in [100, 75, 50, 25] {
            let opItem = NSMenuItem(title: "  \(percent)%", action: #selector(setOpacity(_:)), keyEquivalent: "")
            opItem.target = self
            opItem.tag = percent
            opItem.representedObject = pin
            if Int((pin.opacity * 100).rounded()) == percent { opItem.state = .on }
            submenu.addItem(opItem)
        }

        submenu.addItem(.separator())
        let clickThrough = NSMenuItem(title: "Click‑through", action: #selector(toggleClickThrough(_:)), keyEquivalent: "")
        clickThrough.target = self
        clickThrough.representedObject = pin
        clickThrough.state = pin.isClickThrough ? .on : .off
        submenu.addItem(clickThrough)

        submenu.addItem(.separator())
        let unpin = NSMenuItem(title: "Desfixar", action: #selector(unpin(_:)), keyEquivalent: "")
        unpin.target = self
        unpin.representedObject = pin
        submenu.addItem(unpin)

        item.submenu = submenu
        return item
    }

    @discardableResult
    private func add(to menu: NSMenu, title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
        return item
    }

    // MARK: Actions

    @objc private func pinFrontmost() { manager.pinFrontmost() }
    @objc private func unpinLast() { manager.unpinLast() }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func grantScreen() { Permissions.requestScreenRecording(); Permissions.openScreenRecordingSettings() }
    @objc private func grantAccessibility() { Permissions.requestAccessibility(); Permissions.openAccessibilitySettings() }

    @objc private func setOpacity(_ sender: NSMenuItem) {
        (sender.representedObject as? PinnedWindow)?.setOpacity(Double(sender.tag) / 100.0)
    }
    @objc private func toggleClickThrough(_ sender: NSMenuItem) {
        guard let pin = sender.representedObject as? PinnedWindow else { return }
        pin.setClickThrough(!pin.isClickThrough)
    }
    @objc private func unpin(_ sender: NSMenuItem) {
        guard let pin = sender.representedObject as? PinnedWindow else { return }
        manager.unpin(pin)
    }
}
