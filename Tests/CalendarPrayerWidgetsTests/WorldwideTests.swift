import XCTest

@testable import CalendarPrayerWidgets

final class WorldwideTests: XCTestCase {
  private let store = CityStore.shared

  private func schedule(
    _ city: City, _ day: String, _ options: PrayerOptions = PrayerOptions()
  ) -> PrayerSchedule {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = city.timeZone
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    return PrayerSchedule(now: formatter.date(from: day)!, city: city, options: options)
  }

  func testCityListIsComplete() {
    let cities = store.all
    XCTAssertGreaterThan(cities.count, 50_000)
    XCTAssertEqual(Set(cities.map(\.id)).count, cities.count)
    let unknownZones = Set(cities.map(\.timeZoneID)).filter { TimeZone(identifier: $0) == nil }
    XCTAssertEqual(unknownZones, [])
  }

  func testSearchFindsPlacesTheWayPeopleTypeThem() {
    for (query, name, country) in [
      ("london", "London", "GB"), ("London canada", "London", "CA"), ("lond", "London", "GB"),
      ("القاهرة", "Cairo", "EG"), ("القاهره", "Cairo", "EG"), ("mecca", "Makkah", "SA"),
      ("sao paulo", "São Paulo", "BR"), ("São Paulo", "São Paulo", "BR"),
      ("new york", "New York City", "US"), ("ISTANBUL", "Istanbul", "TR"),
      ("jakarta indonesia", "Jakarta", "ID"),
    ] {
      let first = store.search(query).first
      XCTAssertEqual(first?.name, name, query)
      XCTAssertEqual(first?.countryCode, country, query)
    }
    XCTAssertEqual(store.search("  "), [])
    XCTAssertEqual(store.search("zzzzqqqq"), [])
  }

  func testFirstCityComesFromTheTimeZone() {
    XCTAssertEqual(store.guess(timeZoneID: "Europe/London", regionCode: "US").name, "London")
    XCTAssertEqual(store.guess(timeZoneID: "Unknown/Zone", regionCode: "EG").name, "Cairo")
    XCTAssertEqual(store.guess(timeZoneID: "Unknown/Zone", regionCode: nil), .mecca)
  }

  /// Includes the far north and south, and both sides of the date line.
  func testTimesAreInOrderEverywhereAllYear() {
    let cities = [
      "london", "tromso", "longyearbyen", "reykjavik", "ushuaia", "auckland", "apia", "jakarta",
      "makkah", "new york", "anchorage", "suva", "honolulu",
    ].map { store.search($0)[0] }
    for city in cities {
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = city.timeZone
      for month in 1...12 {
        for day in [1, 11, 21] {
          let now = calendar.date(
            from: DateComponents(year: 2027, month: month, day: day, hour: 12))!
          for method in PrayerMethod.allCases {
            var options = PrayerOptions()
            options.method = method
            let result = PrayerSchedule(now: now, city: city, options: options)
            let dates = result.today.map(\.date)
            let label = "\(city.name) \(method) 2027-\(month)-\(day)"
            XCTAssertEqual(dates, dates.sorted(), label)
            XCTAssertTrue(calendar.isDate(dates[2], inSameDayAs: now), label)
            XCTAssertGreaterThan(result.next.date, now, label)
          }
        }
      }
    }
  }

  func testIshaAfterMidnightIsStillTheNextPrayer() {
    var options = PrayerOptions()
    options.method = .muslimWorldLeague
    options.highLatitude = .middleOfTheNight
    let result = schedule(store.search("london")[0], "2027-06-21 00:15", options)
    XCTAssertEqual(result.next.prayer, .isha)
    XCTAssertTrue(result.today.contains(result.next))
  }

  func testHanafiAsrIsLaterAndAdjustmentsApply() {
    let city = store.search("karachi")[0]
    let standard = schedule(city, "2027-03-01 12:00").today
    var options = PrayerOptions()
    options.hanafiAsr = true
    options.adjustments[Prayer.isha.rawValue] = -5
    let changed = schedule(city, "2027-03-01 12:00", options).today
    XCTAssertGreaterThan(changed[3].date, standard[3].date)
    XCTAssertEqual(changed[5].date, standard[5].date.addingTimeInterval(-5 * 60))
    XCTAssertEqual(changed[0], standard[0])
  }

  func testUmmAlQuraIshaIsLaterInRamadan() {
    func gap(_ day: String) -> TimeInterval {
      let today = schedule(.mecca, day).today
      return today[5].date.timeIntervalSince(today[4].date) / 60
    }
    XCTAssertEqual(gap("2027-01-15 12:00"), 90)
    XCTAssertEqual(gap("2027-02-20 12:00"), 120)  // 13 Ramadan 1448
  }
}
