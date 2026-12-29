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
