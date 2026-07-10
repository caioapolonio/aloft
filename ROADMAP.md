# Aloft — Roadmap

The state of the project and the planned work ahead. From here on, all commits follow
[Conventional Commits](https://www.conventionalcommits.org/) — ideally one phase per
branch/PR, with CI green before merge.

_Last updated: 2026-07-10._

## ✅ Done (v0.1.0)

- Menu-bar app (pure AppKit, no dependencies); live mirror via **ScreenCaptureKit** in a
  floating `NSPanel` (`.floating` level, shown across all Spaces).
- Pin/unpin the frontmost window (**⌥P / ⌥U**) and from the menu; the mirror **follows** the
  real window (AXObserver); clicking it **activates the real app**; per-pin **opacity** and
  **click-through**; **auto-unpin** when the window closes or the app quits.
- Private `_AXUIElementGetWindow` bridge (AX → `CGWindowID`); Screen Recording + Accessibility
  permissions.
- Built via **SwiftPM + `build-app.sh`** (ad-hoc bundle). Repo scaffolding: README + badges,
  MIT LICENSE, CONTRIBUTING, CODE_OF_CONDUCT, CHANGELOG, issue/PR templates, and **green CI**
  (`swift build`, debug + release).

## 🚧 Planned work — by phase (recommended order)

| Phase | Goal | Conventional commit(s) |
|-------|------|------------------------|
| **P1 · English UI** | Switch all UI strings (currently pt-BR) to English | `refactor(i18n): switch UI strings to English` |
| **P2 · Identity** | App icon (`.icns`) + menu-bar glyph; demo GIF / screenshots in README | `feat: add app icon` · `docs: add demo gif and screenshots` |
| **P3 · Settings & shortcuts** | Configurable shortcuts (KeyboardShortcuts; safe default **⌥⌘P**), a **Settings** window, **launch at login** (`SMAppService`) | `feat(hotkeys): configurable shortcuts` · `feat: settings window` · `feat: launch at login` |
| **P4 · Core robustness** | Multi-display coords; update capture resolution on resize; handle minimize; window titles in menu; fps throttling | `fix(mirror): correct multi-display mapping` · `fix(capture): update resolution on resize` · `feat(mirror): pause on minimize` · `feat(menu): show window titles` · `perf(capture): throttle fps when idle/occluded` |
| **P5 · Window picker** | Pin **any** window (not just the frontmost) with live thumbnails | `feat: window picker with thumbnails` |
| **P6 · Distribution** | `checkout@v5`; **notarized DMG**; tag-triggered release workflow; **Homebrew cask**; **v0.1.0** release | `ci: bump actions/checkout to v5` · `build: notarized DMG` · `ci: release workflow` · `chore(release): v0.1.0` |
| **P7 · Quality (ongoing)** | Coordinate-conversion unit tests; SwiftLint in CI | `test: coordinate conversion tests` · `chore: add swiftlint` · `ci: run swiftlint` |

## 💡 Improvement backlog (from a code review)

### Features
- [ ] Window picker with live thumbnails (any window); "pin the window under the cursor".
- [ ] Panel/list to manage multiple pins; shortcut to cycle between pins.
- [ ] Snapshot mode (frozen image instead of live video).
- [ ] Remember/restore pins and per-app preferences (opacity / click-through).
- [ ] Re-attach (resume following) after detaching; "lock position".

### Capture / quality
- [ ] Reconfigure capture resolution on resize (fixes blur) — `PinnedWindow.swift:105-106`.
- [ ] Throttle fps when occluded/idle/hidden; raise when active (battery/GPU).
- [ ] Handle minimize / deminiaturize (`kAXWindowMiniaturized`).
- [ ] Visible indicator when the frame is frozen (source fully covered).
- [ ] Options: include cursor / capture audio (useful for video).

### UX / UI
- [ ] **English UI** (P1), then EN + pt-BR localization.
- [ ] App icon + branded menu-bar glyph.
- [ ] Permissions onboarding window (clearer than the menu warnings).
- [ ] Visible resize grip / aspect indicator; show the **window title** (not just the app name).
- [ ] Settings window (shortcuts, default opacity, launch at login, capture fps).
- [ ] VoiceOver / accessibility labels on the controls.

### Robustness
- [ ] Multi-display coordinates + recover an off-screen panel on display reconfiguration — `AXHelpers.swift`.
- [ ] Safer frontmost-window resolution (skip minimized/atypical windows; apps with no AX windows) — `WindowResolver.swift`.
- [ ] Avoid ⌥P intercepting the "π" dead key: default to **⌥⌘P** and make it configurable.
- [ ] Tear down the AXObserver by removing notifications; guided relaunch when Screen Recording needs a restart.

### Distribution / project
- [ ] Notarized DMG + **GitHub Release** (v0.1.0) + **Homebrew cask**.
- [ ] Stable self-signed identity for development (avoids re-granting TCC on every rebuild).
- [ ] CI: `checkout@v5`, SwiftLint, unit tests.
- [ ] Auto-update (Sparkle) — future.

## Conventions

- **Conventional Commits**: `feat`, `fix`, `refactor`, `perf`, `docs`, `chore`, `ci`, `build`, `test`.
- One phase ≈ one PR; **CI must pass**; update `CHANGELOG.md` for user-facing changes.
