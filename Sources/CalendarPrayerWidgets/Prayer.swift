// Prayer times for Egypt.
// Calculation: Egyptian General Authority of Survey (Fajr 19.5°, Isha 17.5°, Asr Shafi'i).
import Foundation

// MARK: - Model

struct City: Hashable, Identifiable {
  let name: String
  let latitude: Double
  let longitude: Double
  var id: String { name }
}

let egyptianCities: [City] = [
  City(name: "Cairo", latitude: 30.0444, longitude: 31.2357),
  City(name: "Giza", latitude: 30.0131, longitude: 31.2089),
  City(name: "Alexandria", latitude: 31.2001, longitude: 29.9187),
  City(name: "Port Said", latitude: 31.2653, longitude: 32.3019),
  City(name: "Suez", latitude: 29.9668, longitude: 32.5498),
  City(name: "Mansoura", latitude: 31.0409, longitude: 31.3785),
  City(name: "Tanta", latitude: 30.7865, longitude: 31.0004),
  City(name: "Ismailia", latitude: 30.5965, longitude: 32.2715),
  City(name: "Asyut", latitude: 27.1783, longitude: 31.1859),
  City(name: "Luxor", latitude: 25.6872, longitude: 32.6396),
  City(name: "Aswan", latitude: 24.0889, longitude: 32.8998),
  City(name: "Hurghada", latitude: 27.2579, longitude: 33.8116),
  City(name: "Sharm El Sheikh", latitude: 27.9158, longitude: 34.3300),
]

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

// MARK: - Calculation (PrayTimes.org algorithm)

enum PrayerCalculator {
  static let fajrAngle = 19.5
  static let ishaAngle = 17.5
  static let sunsetAngle = 0.833
  static let asrShadowFactor = 1.0

  static func times(on day: Date, city: City, timeZone: TimeZone) -> [PrayerTime] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let parts = calendar.dateComponents([.year, .month, .day], from: day)
    guard let year = parts.year, let month = parts.month, let dayOfMonth = parts.day else {
      return []
    }

    let julian = julianDate(year: year, month: month, day: dayOfMonth) - city.longitude / (15 * 24)
    let lat = city.latitude

    // Day portions of the initial guesses, refined twice.
    var hours: [Double] = [5, 6, 12, 13, 18, 18]
    for _ in 0..<2 {
      let t = hours.map { $0 / 24 }
      hours = [
        sunAngleTime(julian + t[0], angle: fajrAngle, latitude: lat, counterClockwise: true),
        sunAngleTime(julian + t[1], angle: sunsetAngle, latitude: lat, counterClockwise: true),
        midDay(julian + t[2]),
        asrTime(julian + t[3], latitude: lat),
        sunAngleTime(julian + t[4], angle: sunsetAngle, latitude: lat, counterClockwise: false),
        sunAngleTime(julian + t[5], angle: ishaAngle, latitude: lat, counterClockwise: false),
      ]
    }

    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(identifier: "UTC")!
    guard
      let utcMidnight = utc.date(from: DateComponents(year: year, month: month, day: dayOfMonth))
    else { return [] }

    return zip(Prayer.allCases, hours).map { prayer, solarHours in
      // solarHours is local solar time; convert to UTC hours.
      let utcHours = solarHours - city.longitude / 15
      // Round up to the minute, as Egyptian calendars do.
      let rounded = (utcHours * 60).rounded(.up) / 60
      return PrayerTime(prayer: prayer, date: utcMidnight.addingTimeInterval(rounded * 3600))
    }
  }

  private static func julianDate(year: Int, month: Int, day: Int) -> Double {
    var y = Double(year)
    var m = Double(month)
    if m <= 2 {
      y -= 1
      m += 12
    }
    let a = (y / 100).rounded(.down)
    let b = 2 - a + (a / 4).rounded(.down)
    return (365.25 * (y + 4716)).rounded(.down) + (30.6001 * (m + 1)).rounded(.down) + Double(day)
      + b - 1524.5
  }

  private static func sunPosition(_ jd: Double) -> (declination: Double, equation: Double) {
    let d = jd - 2451545.0
    let g = fixAngle(357.529 + 0.98560028 * d)
    let q = fixAngle(280.459 + 0.98564736 * d)
    let l = fixAngle(q + 1.915 * dsin(g) + 0.020 * dsin(2 * g))
    let e = 23.439 - 0.00000036 * d
    let ra = datan2(dcos(e) * dsin(l), dcos(l)) / 15
    let equation = q / 15 - fixHour(ra)
    let declination = dasin(dsin(e) * dsin(l))
    return (declination, equation)
  }

  private static func midDay(_ jd: Double) -> Double {
    fixHour(12 - sunPosition(jd).equation)
  }

  private static func sunAngleTime(
    _ jd: Double, angle: Double, latitude: Double, counterClockwise: Bool
  ) -> Double {
    let decl = sunPosition(jd).declination
    let noon = midDay(jd)
    let x = (-dsin(angle) - dsin(decl) * dsin(latitude)) / (dcos(decl) * dcos(latitude))
    let t = dacos(min(1, max(-1, x))) / 15
    return noon + (counterClockwise ? -t : t)
  }

  private static func asrTime(_ jd: Double, latitude: Double) -> Double {
    let decl = sunPosition(jd).declination
    let angle = -datan(1 / (asrShadowFactor + dtan(abs(latitude - decl))))
    return sunAngleTime(jd, angle: angle, latitude: latitude, counterClockwise: false)
  }

  private static func dsin(_ d: Double) -> Double { sin(d * .pi / 180) }
  private static func dcos(_ d: Double) -> Double { cos(d * .pi / 180) }
  private static func dtan(_ d: Double) -> Double { tan(d * .pi / 180) }
  private static func dasin(_ x: Double) -> Double { asin(x) * 180 / .pi }
  private static func dacos(_ x: Double) -> Double { acos(x) * 180 / .pi }
  private static func datan(_ x: Double) -> Double { atan(x) * 180 / .pi }
  private static func datan2(_ y: Double, _ x: Double) -> Double { atan2(y, x) * 180 / .pi }
  private static func fixAngle(_ a: Double) -> Double {
    let r = a.truncatingRemainder(dividingBy: 360)
    return r < 0 ? r + 360 : r
  }
  private static func fixHour(_ h: Double) -> Double {
    let r = h.truncatingRemainder(dividingBy: 24)
    return r < 0 ? r + 24 : r
  }
}

// MARK: - Schedule

/// Today's prayer times and the next prayer, as of `now`.
struct PrayerSchedule {
  static let timeZone = TimeZone(identifier: "Africa/Cairo")!

  let now: Date
  let today: [PrayerTime]
  let next: PrayerTime

  init(now: Date, city: City) {
    self.now = now
    today = PrayerCalculator.times(on: now, city: city, timeZone: Self.timeZone)
    next =
      today.first { $0.date > now }
      ?? PrayerCalculator.times(
        on: now.addingTimeInterval(24 * 3600), city: city, timeZone: Self.timeZone)[0]
  }

  var isSoon: Bool { next.date.timeIntervalSince(now) <= 30 * 60 }

  var countdown: String {
    let minutes = Int((next.date.timeIntervalSince(now) / 60).rounded(.up))
    let h = minutes / 60
    let m = minutes % 60
    return h > 0 ? "in \(h)h \(m)m" : "in \(m)m"
  }

  func timeText(_ date: Date) -> String {
    date.text("h:mm", timeZone: Self.timeZone)
  }

  func periodText(_ date: Date) -> String {
    date.text("a", timeZone: Self.timeZone)
  }
}
