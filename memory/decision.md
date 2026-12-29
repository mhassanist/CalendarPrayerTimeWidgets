# Decisions (append only)

- **2026-12-29:** One app with three separate cards, replacing three apps: one login item and one copy of the shared code.
- **2026-12-29:** Settings live in a menu bar menu, not a settings window: there are few options, and it must stay reachable when every card is hidden.
- **2026-12-29:** Install with `curl | bash` from GitHub Releases, not npm or Homebrew: users need no Node, Homebrew or Xcode. The app is ad-hoc signed; a browser download would be blocked by Gatekeeper, a `curl` one isn't.
- **2026-12-29:** Bundled GeoNames list for city search, not Apple's online search or GPS: works offline, sends nothing, needs no permission.
- **2026-12-29:** Adhan 1.5.0 replaces our own prayer calculation. The Egyptian method rounds up and drops Adhan's extra Dhuhr minute, which keeps version 1.0's times to within a minute (Asr differs on about a third of days).
- **2026-12-29:** Default methods per country are our choice (`PrayerMethod.recommended`), Muslim World League where there's no clear one.
- **2026-12-29:** MIT licence, chosen by the owner.
- **2026-12-29:** The prayer sound is our own generated chime (`scripts/make-chime.py`), not a recording: no licensing, and soft by design. Off by default.
- **2026-12-29:** Prayer sound is a generated wooden "tn tn te" played twice, chosen by the owner over a slow chime and ten free recordings.
- **2026-12-29:** App icon is three small cards like the widgets (`scripts/make-icon.swift`), chosen by the owner from four, with a simpler drawing at 16 and 32 pixels.
- **2026-12-29:** The Mac App Store build will use the App Sandbox (`packaging/sandbox.entitlements`). It needs no other permissions. The GitHub build stays unsandboxed, so existing users keep their settings.
- **2026-12-29:** The store version is built with Xcode (`AppStore.xcodeproj`) for proper signing and upload; the GitHub version still uses `build.sh`. Both read `VERSION` and share all code. They have different bundle IDs, so settings don't carry over.
