# Contributing to Aloft

Thanks for your interest in improving Aloft! It's a small, dependency-free macOS
menu-bar app, so it's easy to get started.

## Prerequisites

- macOS 13 (Ventura) or later
- Xcode command-line tools (`xcode-select --install`) or full Xcode

## Build & run

```sh
./build-app.sh            # compiles via SwiftPM and wraps the binary into build/Aloft.app
open build/Aloft.app
```

On first pin, macOS asks for **Screen Recording** and **Accessibility**. Grant both in
System Settings › Privacy & Security, then pin again. Because local builds are **ad-hoc
signed**, the code hash changes every rebuild, so macOS may drop those grants and ask again —
re-toggle the permission (or sign with a stable self-signed identity for smoother iteration).

To iterate quickly without the bundle you can `swift build`, but the app must run from the
assembled `.app` for the `Info.plist` (agent mode) and TCC permissions to apply.

## Project layout

- `Sources/Aloft/` — all Swift source (pure AppKit + ScreenCaptureKit + Accessibility)
  - `PinnedWindow.swift` — capture + floating panel + AX tracking (the core)
  - `MirrorPanel.swift` — the floating `NSPanel` and its hover controls
  - `WindowResolver.swift`, `AXHelpers.swift` — locate the target window / private AX bridge
  - `StatusBarController.swift`, `PinManager.swift`, `HotkeyManager.swift`, `Permissions.swift`
- `bundle/` — `Info.plist` and entitlements used to assemble the app
- `build-app.sh` — build + package script

## Code style

- Keep it **dependency-free** — system frameworks only.
- Gate newer APIs with `if #available(...)` (deployment target is macOS 13).
- Match the surrounding style; keep comments focused on *why*, not *what*.

## Submitting changes

1. Fork and create a feature branch.
2. Make sure `swift build` (debug and release) succeeds — CI runs both.
3. Test the affected flow in the running app (pin/unpin, follow, opacity, click-through).
4. Open a pull request describing the change and how you verified it.

By contributing you agree that your contributions are licensed under the [MIT License](LICENSE).
