# Aloft

[![CI](https://github.com/caioapolonio/aloft/actions/workflows/ci.yml/badge.svg)](https://github.com/caioapolonio/aloft/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform: macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)

A tiny, open-source macOS menu-bar app that keeps **any** window always on top.

Open the menu-bar item (📌), pin the front window (or press <kbd>⌥P</kbd>), and a live,
always-on-top copy of that window floats above everything — across Spaces and full-screen
apps. Unpin with <kbd>⌥U</kbd> or from the menu.

## Demo

![Aloft](docs/demo.png)

> Placeholder — a real screen recording of pinning a window is on the way.

## How it actually works (and why it's a mirror)

Modern macOS has **no supported way** to change another app's window level to "always on
top". The private `CGSSetWindowLevel` only affects your own process's windows, code
injection (Afloat/SIMBL) is dead, and the yabai approach requires disabling SIP.

So Aloft does what the best current tools (Floaty, PinWindow) do: it captures the target
window live with **ScreenCaptureKit** and draws that mirror inside its **own** floating
`NSPanel` — a window we _are_ allowed to keep on top. Consequences:

- The pinned window is a **live mirror (video)**, not the real window — it's for _viewing_.
- **Clicking the mirror activates the real app** (brings it to the front). You can't type
  into the mirror.
- It needs **Screen Recording** (to capture) and **Accessibility** (to locate and follow the
  window) permissions.

Perfect for keeping a music mini-player, a video, a chat, or reference docs visible while you
work in another app.

## Requirements

- macOS 13 (Ventura) or later
- Xcode command-line tools / Swift toolchain (to build)

## Build & run

```sh
./build-app.sh          # builds build/Aloft.app (ad-hoc signed)
open build/Aloft.app
```

On first pin, macOS will ask for **Screen Recording** and **Accessibility**. Grant both in
System Settings › Privacy & Security, then pin again. (After granting Screen Recording you may
need to relaunch the app.)

## Usage

- **⌥P** — pin the frontmost window · **⌥U** — unpin the most recent
- **Menu bar 📌** — pin the front window, and per-pin controls (opacity, click-through, unpin)
- **Hover a mirror** — a control strip appears: drag it by the top bar, adjust opacity, toggle
  click-through, or close it
- **Click the mirror body** — brings the real app to the front
- Mirrors **follow** the real window as you move/resize it, until you drag the mirror yourself
- A pin disappears automatically when its window closes or its app quits

## Known limitations

- If the source window is **fully covered**, macOS throttles capture and the mirror freezes on
  the last frame.
- Mirrors don't overlay **full-screen** apps living on another Space.
- Each pin runs its own ~60 fps capture, so GPU/CPU use scales with the number of pins.
- <kbd>⌥P</kbd>/<kbd>⌥U</kbd> are fixed for now (configurable shortcuts are planned).

## Privacy & Security

Aloft is **local-only**: it makes no network requests and collects no telemetry — captured
pixels never leave your Mac. It requests only **Screen Recording** and **Accessibility**, links
only Apple system frameworks (no third-party runtime dependencies), and uses a single private
API (`_AXUIElementGetWindow`) to *read* window identity — it never modifies other apps. Because
the Accessibility APIs are incompatible with the App Sandbox, Aloft runs unsandboxed and ships
outside the Mac App Store.

Found a security issue? Please report it privately — see [SECURITY.md](SECURITY.md).

## Development

- Pure AppKit + ScreenCaptureKit + Accessibility. No third-party dependencies.
- `Sources/Aloft/` holds the code; `bundle/` holds `Info.plist` + entitlements;
  `build-app.sh` compiles via SwiftPM and wraps the binary into a `.app`.
- Because the app is **ad-hoc signed**, its code hash changes on every rebuild, so macOS may
  drop the granted permissions and ask again. For smoother iteration, sign with a stable
  self-signed identity.
- See [CONTRIBUTING.md](CONTRIBUTING.md) for the full guide.
- Planned work and the improvement backlog live in [ROADMAP.md](ROADMAP.md).

## Credits

Approach inspired by [`justwy/PinWindow`](https://github.com/justwy/PinWindow) (MIT) and
Floaty. Uses the well-known private `_AXUIElementGetWindow` bridge to map accessibility
windows to capture ids.

## License

MIT — see [LICENSE](LICENSE).
