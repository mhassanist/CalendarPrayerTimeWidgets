# Decisions (append only)

- **2026-12-29:** One app with three separate cards, replacing three apps: one login item and one copy of the shared code.
- **2026-12-29:** Settings live in a menu bar menu, not a settings window: there are few options, and it must stay reachable when every card is hidden.
- **2026-12-29:** Install with `curl | bash` from GitHub Releases, not npm or Homebrew: users need no Node, Homebrew or Xcode. The app is ad-hoc signed; a browser download would be blocked by Gatekeeper, a `curl` one isn't.
