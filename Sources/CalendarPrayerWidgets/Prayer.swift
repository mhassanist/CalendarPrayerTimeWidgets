// Prayer times for any city, calculated offline with the Adhan library.
import Adhan
import Foundation

enum Prayer: Int, CaseIterable, Identifiable {
  case fajr, sunrise, dhuhr, asr, maghrib, isha
  var id: Int { rawValue }

  var english: String {
    switch self {
    case .fajr: "Fajr"
    case .sunrise: "Sunrise"
    case .dhuhr: "Dhuhr"
    case .asr: "Asr"
    case .maghrib: "Maghrib"
    case .isha: "Isha"
    }
  }

  var arabic: String {
    switch self {
    case .fajr: "الفجر"
    case .sunrise: "الشروق"
    case .dhuhr: "الظهر"
    case .asr: "العصر"
    case .maghrib: "المغرب"
    case .isha: "العشاء"
    }
  }
}

struct PrayerTime: Identifiable, Equatable {
  let prayer: Prayer
  let date: Date
  var id: Date { date }
}

/// The prayer times to show and the next prayer, as of `now`.
struct PrayerSchedule {
  let now: Date
  let city: City
  let today: [PrayerTime]
  let next: PrayerTime

  init(now: Date, city: City, options: PrayerOptions = PrayerOptions()) {
    self.now = now
    self.city = city
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = city.timeZone
    let days = (-1...1).map { offset in
      Self.times(
        on: calendar.date(byAdding: .day, value: offset, to: now)!, calendar: calendar,
        city: city, options: options)
    }
    let upcoming = days.map { $0.filter { $0.date > now }.min { $0.date < $1.date } }
    // In northern summers Isha can fall after midnight, so yesterday's may still be ahead.
    today = upcoming[0] == nil ? days[1] : days[0]
    next = upcoming.compactMap { $0 }.first ?? days[2][0]
  }

  func isSoon(within minutes: Int) -> Bool {
    next.date.timeIntervalSince(now) <= Double(minutes) * 60
  }

  var countdown: String {
    let minutes = Int((next.date.timeIntervalSince(now) / 60).rounded(.up))
    let h = minutes / 60
    let m = minutes % 60
    return h > 0 ? "in \(h)h \(m)m" : "in \(m)m"
  }

  func timeText(_ date: Date) -> String {
    date.text("h:mm", timeZone: city.timeZone)
  }

  func periodText(_ date: Date) -> String {
    date.text("a", timeZone: city.timeZone)
  }

  private static func times(
    on day: Date, calendar: Calendar, city: City, options: PrayerOptions
  ) -> [PrayerTime] {
    var hijri = Calendar(identifier: .islamicUmmAlQura)
    hijri.timeZone = city.timeZone
    let parameters = options.parameters(
      for: city, isRamadan: hijri.component(.month, from: day) == 9)

    // Adhan works in solar days. Near the date line those can be a day off the
    // local date, so take the one whose Dhuhr falls on the day asked for.
    let candidates = [0, -1, 1].map { offset in
      times(
        on: calendar.dateComponents(
          [.year, .month, .day], from: calendar.date(byAdding: .day, value: offset, to: day)!),
        city: city, parameters: parameters)
    }
    let match = candidates.first { calendar.isDate($0.dhuhr, inSameDayAs: day) } ?? candidates[0]
    return [
      PrayerTime(prayer: .fajr, date: match.fajr),
      PrayerTime(prayer: .sunrise, date: match.sunrise),
      PrayerTime(prayer: .dhuhr, date: match.dhuhr),
      PrayerTime(prayer: .asr, date: match.asr),
      PrayerTime(prayer: .maghrib, date: match.maghrib),
      PrayerTime(prayer: .isha, date: match.isha),
    ]
  }

  /// Near the poles, on days when the sun barely rises or sets (or doesn't at all),
  /// uses the nearest latitude that gives usable times.
  private static func times(
    on date: DateComponents, city: City, parameters: CalculationParameters
  ) -> PrayerTimes {
    // The user's own adjustments mustn't affect which latitude is used.
    var unadjusted = parameters
    unadjusted.adjustments = PrayerAdjustments()
    var latitude = city.latitude
    while true {
      let coordinates = Coordinates(latitude: latitude, longitude: city.longitude)
      if let plain = PrayerTimes(
        coordinates: coordinates, date: date, calculationParameters: unadjusted),
        isUsable(plain),
        let times = PrayerTimes(
          coordinates: coordinates, date: date, calculationParameters: parameters)
      {
        return times
      }
      precondition(latitude != 0, "The sun always rises and sets at the equator")
      latitude = latitude > 0 ? max(0, latitude - 0.5) : min(0, latitude + 0.5)
    }
  }

  /// Adhan can return times out of order when the sun only just clears the horizon.
  private static func isUsable(_ times: PrayerTimes) -> Bool {
    let dates = [times.fajr, times.sunrise, times.dhuhr, times.asr, times.maghrib, times.isha]
    return zip(dates, dates.dropFirst()).allSatisfy { $1.timeIntervalSince($0) >= 10 * 60 }
  }
}
