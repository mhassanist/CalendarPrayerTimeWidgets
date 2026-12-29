import XCTest

@testable import CalendarPrayerWidgets

final class WidgetTests: XCTestCase {
  private let cairo = TimeZone(identifier: "Africa/Cairo")!

  private func date(_ text: String) -> Date {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = cairo
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    return formatter.date(from: text)!
  }

  private func temporaryDefaults() -> UserDefaults {
    let name = "test.\(UUID().uuidString)"
    addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
    return UserDefaults(suiteName: name)!
  }

  func testPrayerTimesMatchTheOldWidget() {
    let schedule = PrayerSchedule(now: date("2026-12-29 12:27"), city: LegacyCities.cairo)
    XCTAssertEqual(
      schedule.today.map { schedule.timeText($0.date) },
      ["5:18", "6:51", "11:58", "2:46", "5:05", "6:28"])
    XCTAssertEqual(schedule.next.prayer, .asr)
    XCTAssertEqual(schedule.countdown, "in 2h 19m")
    XCTAssertFalse(schedule.isSoon(within: 30))
    XCTAssertFalse(schedule.isSoon(within: 138))
    XCTAssertTrue(schedule.isSoon(within: 139))
    XCTAssertFalse(schedule.isSoon(within: 0))
  }

  func testAfterIshaTheNextPrayerIsTomorrowsFajr() {
    let now = date("2026-12-29 23:00")
    let schedule = PrayerSchedule(now: now, city: LegacyCities.cairo)
    XCTAssertEqual(schedule.next.prayer, .fajr)
    XCTAssertGreaterThan(schedule.next.date, now)
  }

  func testMonthGridHighlightsOnlyToday() {
    let grid = MonthGrid(now: date("2026-12-29 12:00"), firstWeekday: 2, timeZone: cairo)
    let days = grid.weeks.flatMap { $0 }
    XCTAssertEqual(days.count, 42)
    XCTAssertEqual(grid.weekdayNames.first, "Mon")
    XCTAssertEqual(days.first?.number, 30)
    XCTAssertEqual(days.filter(\.isInMonth).map(\.number), Array(1...31))
    XCTAssertEqual(days.filter(\.isToday).map(\.number), [29])
  }

  func testMonthGridMovesToTheNewDayAtMidnight() {
    let grid = MonthGrid(now: date("2027-01-01 00:00"), firstWeekday: 7, timeZone: cairo)
    let today = grid.weeks.flatMap { $0 }.filter(\.isToday)
    XCTAssertEqual(today.map(\.number), [1])
    XCTAssertEqual(grid.weekdayNames.first, "Sat")
    XCTAssertEqual(grid.weeks.flatMap { $0 }.filter(\.isInMonth).count, 31)
  }

  func testNextMinuteIsAlwaysLater() {
    let start = date("2026-12-29 12:27")
    XCTAssertEqual(TimeModel.nextMinute(after: start), date("2026-12-29 12:28"))
    XCTAssertEqual(
      TimeModel.nextMinute(after: start.addingTimeInterval(59.9)), date("2026-12-29 12:28"))
  }

  @MainActor
  func testChoicesAreRemembered() {
    let defaults = temporaryDefaults()
    let settings = WidgetSettings(defaults: defaults) { .mecca }
    XCTAssertTrue(settings.isFirstLaunch)
    XCTAssertEqual(settings.city, .mecca)
    XCTAssertEqual(settings.visible, Set(WidgetKind.allCases))
    XCTAssertEqual(settings.soonMinutes, 30)
    XCTAssertFalse(settings.playsSound)
    settings.soonMinutes = 0
    settings.playsSound = true
    settings.setVisible(false, .clock)
    settings.city = CityStore.shared.search("london")[0]
    settings.prayerOptions.method = .karachi
    settings.prayerOptions.hanafiAsr = true
    settings.prayerOptions.adjustments[Prayer.fajr.rawValue] = 3

    let reopened = WidgetSettings(defaults: defaults) { .mecca }
    XCTAssertFalse(reopened.isFirstLaunch)
    XCTAssertEqual(reopened.visible, [.prayer, .calendar])
    XCTAssertEqual(reopened.soonMinutes, 0)
    XCTAssertTrue(reopened.playsSound)
    XCTAssertEqual(reopened.city, settings.city)
    XCTAssertEqual(reopened.prayerOptions, settings.prayerOptions)
  }

  /// On this day in Cairo: sunrise 6:51, Asr 2:46 PM.
  @MainActor
  func testSoundPlaysOncePerPrayerAndNotLate() {
    func arrived(_ previous: String, _ now: String, seconds: Double = 0) -> Prayer? {
      PrayerSound.prayerArrived(
        since: date("2026-12-29 \(previous)"),
        now: date("2026-12-29 \(now)").addingTimeInterval(seconds),
        city: LegacyCities.cairo, options: PrayerOptions())
    }
    XCTAssertNil(arrived("14:44", "14:45"))
    XCTAssertEqual(arrived("14:45", "14:46", seconds: 0.01), .asr)
    XCTAssertNil(arrived("14:46", "14:47"), "already played")
    XCTAssertNil(arrived("06:50", "06:51"), "sunrise isn't a prayer")
    XCTAssertEqual(arrived("09:00", "14:46", seconds: 40), .asr, "woke up just after")
    XCTAssertNil(arrived("09:00", "15:10"), "woke up long after")
  }

  @MainActor
  func testSoundOnlyPlaysWhenTurnedOn() {
    let settings = WidgetSettings(defaults: temporaryDefaults()) { LegacyCities.cairo }
    let time = TimeModel(now: date("2026-12-29 14:45"))
    var plays = 0
    let sound = PrayerSound(time: time, settings: settings) { plays += 1 }

    time.set(date("2026-12-29 14:46"))
    XCTAssertEqual(plays, 0)

    settings.playsSound = true
    time.set(date("2026-12-29 14:45"))
    time.set(date("2026-12-29 14:46"))
    time.set(date("2026-12-29 14:46"))
    time.set(date("2026-12-29 14:47"))
    XCTAssertEqual(plays, 1)
    withExtendedLifetime(sound) {}
  }

  func testChimeCanBePlayed() throws {
    let url = try XCTUnwrap(Bundle.appResource("chime", "m4a"))
    let sound = try XCTUnwrap(NSSound(contentsOf: url, byReference: true))
    XCTAssertEqual(sound.duration, 3.25, accuracy: 0.2)
  }

  @MainActor
  func testUpdatingFromVersion1KeepsTheCity() {
    let picked = temporaryDefaults()
    picked.set("Luxor", forKey: WidgetSettings.legacyCityKey)
    XCTAssertEqual(WidgetSettings(defaults: picked) { .mecca }.city.name, "Luxor")

    let neverPicked = temporaryDefaults()
    neverPicked.set("1 2 3 4", forKey: WidgetKind.clock.frameKey)
    let settings = WidgetSettings(defaults: neverPicked) { .mecca }
    XCTAssertEqual(settings.city, LegacyCities.cairo)
    XCTAssertFalse(settings.isFirstLaunch)
  }

  @MainActor
  func testImportCopiesOldValuesButKeepsNewerOnes() {
    let defaults = temporaryDefaults()
    let old = temporaryDefaults()
    old.set("Luxor", forKey: WidgetSettings.legacyCityKey)
    for kind in WidgetKind.allCases { old.set("old \(kind)", forKey: kind.frameKey) }
    defaults.set("newer", forKey: WidgetKind.clock.frameKey)

    WidgetSettings.importLegacy(into: defaults) { _ in old }

    XCTAssertEqual(defaults.string(forKey: WidgetSettings.legacyCityKey), "Luxor")
    XCTAssertEqual(defaults.string(forKey: WidgetKind.prayer.frameKey), "old prayer")
    XCTAssertEqual(defaults.string(forKey: WidgetKind.clock.frameKey), "newer")
  }
}
