# Aloft — Roadmap

The state of the project and the planned work ahead. From here on, all commits follow
[Conventional Commits](https://www.conventionalcommits.org/) — ideally one phase per
branch/PR, with CI green before merge.

_Last updated: 2026-07-12._

## ✅ Done

**Core (v0.1.0)**
- Menu-bar app (pure AppKit, no dependencies); live mirror via **ScreenCaptureKit** in a
  floating `NSPanel` (`.floating` level, shown across all Spaces).
- Pin/unpin the frontmost window (**⌥P / ⌥U**) and from the menu; the mirror **follows** the
  real window (AXObserver); clicking it **activates the real app**; per-pin **opacity** and
  **click-through**; **auto-unpin** when the window closes or the app quits.
- Private `_AXUIElementGetWindow` bridge (AX → `CGWindowID`); Screen Recording + Accessibility.
- Built via **SwiftPM + `build-app.sh`** (ad-hoc bundle). Full OSS scaffolding + **green CI**.

**P1 · English UI** — all user-facing strings switched from pt-BR to English.

**P2 · Identity** — code-generated app icon (`scripts/make-icon.swift`) wired into the bundle;
demo placeholder image in the README (`scripts/make-demo.swift`).

**Security baseline** — `SECURITY.md`; Dependabot (GitHub Actions); least-privilege CI
(`permissions: contents: read`, `actions/checkout@v5`); minimal entitlements (dropped the
unneeded `disable-library-validation`).

## 🚧 Planned work — by phase (recommended order)

| Phase | Goal | Conventional commit(s) |
|-------|------|------------------------|
| **P3 · Settings & shortcuts** | Configurable shortcuts (KeyboardShortcuts; safe default **⌥⌘P**), a **Settings** window, **launch at login** (`SMAppService`) | `feat(hotkeys): configurable shortcuts` · `feat: settings window` · `feat: launch at login` |
| **P4 · Core robustness** | Multi-display coords; update capture resolution on resize; handle minimize; window titles in menu; fps throttling | `fix(mirror): correct multi-display mapping` · `fix(capture): update resolution on resize` · `feat(mirror): pause on minimize` · `feat(menu): show window titles` · `perf(capture): throttle fps when idle/occluded` |
| **P5 · Window picker** | Pin **any** window (not just the frontmost) with live thumbnails | `feat: window picker with thumbnails` |
| **P6 · Distribution** | **Notarized DMG**; tag-triggered release workflow; **Homebrew cask**; **v0.1.0** release | `build: notarized DMG` · `ci: release workflow` · `chore(release): v0.1.0` |
| **P7 · Quality (ongoing)** | Coordinate-conversion unit tests; SwiftLint in CI | `test: coordinate conversion tests` · `chore: add swiftlint` · `ci: run swiftlint` |

## 🔒 Security

Aloft is local-only (no network, no telemetry) and requests only Screen Recording +
Accessibility. See [SECURITY.md](SECURITY.md) for the full posture and how to report issues.

**Done**
- [x] `SECURITY.md` with private vulnerability reporting.
- [x] Least-privilege CI (`permissions: contents: read`), `actions/checkout@v5`.
- [x] Dependabot for GitHub Actions.
- [x] Minimal entitlements (dropped `disable-library-validation`).

**Planned**
- [ ] Developer ID signing + notarization + hardened runtime for releases.
- [ ] Publish release **SHA-256 checksums**; pin them in the Homebrew cask.
- [ ] Pin GitHub Actions by commit **SHA** (Dependabot-managed).
- [ ] Supply-chain review when adding the first dependency (KeyboardShortcuts, P3): pin + audit.
- [ ] In-app permissions onboarding that explains *why* each TCC grant is needed.

## 💡 Improvement backlog (from a code review)

### Features
- [ ] Window picker with live thumbnails (any window); "pin the window under the cursor".
- [ ] Global **"Unpin all"** (menu + shortcut).
- [ ] Panel/list to manage multiple pins; shortcut to cycle between pins.
- [ ] Choose **which display** a mirror lives on.
- [ ] Keep the display awake while a video is pinned.
- [ ] Snapshot mode (frozen image instead of live video).
- [ ] Remember/restore pins and per-app preferences (opacity / click-through).
- [ ] Re-attach (resume following) after detaching; "lock position".

### Capture / quality
- [ ] Reconfigure capture resolution on resize (fixes blur) — `PinnedWindow.swift`.
- [ ] Throttle fps when occluded/idle/hidden; raise when active (battery/GPU).
- [ ] Handle minimize / deminiaturize (`kAXWindowMiniaturized`).
- [ ] Visible indicator when the frame is frozen (source fully covered).
- [ ] Options: include cursor / capture audio (useful for video).

### UX / UI
- [x] English UI.
- [x] App icon.
- [ ] EN + pt-BR localization.
- [ ] Branded menu-bar glyph (currently the SF Symbol `pin`).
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
- [ ] SwiftLint + unit tests in CI.
- [ ] Auto-update (Sparkle) — future.

## Conventions

- **Conventional Commits**: `feat`, `fix`, `refactor`, `perf`, `docs`, `chore`, `ci`, `build`, `test`.
- One phase ≈ one PR; **CI must pass**; update `CHANGELOG.md` for user-facing changes.
