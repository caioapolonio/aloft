import AppKit

// Menu-bar agent: no Dock icon, no main window. LSUIElement in Info.plist plus
// the accessory activation policy keep it out of the Dock and app switcher.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
