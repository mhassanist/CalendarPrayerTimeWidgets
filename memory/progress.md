# Progress

## Combined widgets app
- **Status:** v1.2.0 adds a red countdown setting and an optional prayer sound; v1.1.0 added worldwide cities, calculation methods and a settings window. Published to GitHub with a one-line installer. One app replaced PrayerWidget, ClockWidget and CalendarWidget.
- **In progress:** Mac App Store version 1.3.0, bundle ID `com.msaudi.calendarprayerwidget`, seller inngotech inc. `build-store.sh` makes a signed package (tested, build 1, not uploaded). Listing, review notes and screenshots are in `store/`; `PRIVACY.md` must be pushed before submitting. Remaining: push, upload, App Store Connect entry, owner's screen recording link in the review notes, submit. Icon is not in a GitHub release yet.
- **Next step:** none planned. For a new release: raise `VERSION` in `build.sh`, run `swift test` and `./build.sh`, then attach `dist/CalendarPrayerWidgets.zip` to a new GitHub release.
- **Blockers:** none.
