# Security Policy

## Supported versions

Aloft is pre-1.0. Only the latest `main` (and the most recent release, once tagged) receives
security fixes.

| Version        | Supported |
|----------------|-----------|
| latest `main`  | ✅        |
| older commits  | ❌        |

## Reporting a vulnerability

**Please do not open a public issue for security problems.**

Use GitHub's private reporting: on the repository, go to **Security → Report a vulnerability**
(see [Privately reporting a security vulnerability](https://docs.github.com/en/code-security/security-advisories/guidance-on-reporting-and-writing-information-about-vulnerabilities/privately-reporting-a-security-vulnerability)).
That opens a private advisory thread with the maintainer.

Please include the affected version/commit, your macOS version, reproduction steps, and impact.
Expect an initial response within a few days.

## Security posture

Aloft is deliberately minimal and local:

- **No network, no telemetry.** The app makes no network requests and collects no data — the
  source tree contains no networking APIs, and captured pixels never leave your Mac.
- **Least-privilege permissions.** It requests only **Screen Recording** (to mirror the target
  window via ScreenCaptureKit) and **Accessibility** (to locate and follow the window).
- **No third-party runtime dependencies.** Only Apple system frameworks are linked, keeping the
  supply-chain surface tiny.
- **One private API.** Aloft uses a single undocumented symbol, `_AXUIElementGetWindow`, to map
  an accessibility element to a capture id. It only *reads* window identity; it cannot and does
  not modify other apps. Being unsupported by Apple, it may change across macOS releases.
- **Not sandboxed.** The Accessibility APIs are incompatible with the App Sandbox, so Aloft runs
  unsandboxed and is distributed outside the Mac App Store.

## Build & release integrity

- Local builds are **ad-hoc signed** for development only.
- Releases (planned) will be **Developer ID signed, notarized**, and published with **SHA-256
  checksums**; the Homebrew cask will pin those checksums.
