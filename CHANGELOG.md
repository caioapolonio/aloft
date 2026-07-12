# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- A code-generated **app icon** and a **demo placeholder** image in the README
  (`scripts/make-icon.swift`, `scripts/make-demo.swift`).
- **`SECURITY.md`** with a private vulnerability-reporting policy and the security posture.
- **Dependabot** for GitHub Actions.

### Changed
- All **UI strings are now in English** (were pt-BR).
- **Hardened CI**: least-privilege `permissions: contents: read` and `actions/checkout@v5`.
- **Minimal entitlements**: dropped the unneeded `disable-library-validation`.

## 0.1.0 — 2026-07-10 (initial, not yet tagged)

### Added
- Initial release: a menu-bar app that keeps any macOS window always on top by
  mirroring it live with ScreenCaptureKit inside a floating panel.
- Pin the frontmost window with <kbd>⌥P</kbd>, unpin the most recent with <kbd>⌥U</kbd>,
  or manage pins from the menu-bar menu.
- Mirror follows the source window as it moves/resizes; clicking the mirror activates the
  real app.
- Per-pin opacity and click-through, via a hover control strip and the menu.
- Automatic unpin when the source window closes or its app quits.

[Unreleased]: https://github.com/caioapolonio/aloft/commits/main
