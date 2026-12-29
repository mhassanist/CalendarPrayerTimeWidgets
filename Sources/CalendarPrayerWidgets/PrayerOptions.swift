import Adhan
import Foundation

enum PrayerMethod: String, Codable, CaseIterable, Identifiable {
  case automatic, muslimWorldLeague, egyptian, ummAlQura, karachi, northAmerica
  case moonsightingCommittee, turkey, tehran, dubai, kuwait, qatar
  case singapore, malaysia, indonesia, custom
  var id: String { rawValue }

  var title: String {
    switch self {
    case .automatic: "Automatic"
    case .muslimWorldLeague: "Muslim World League"
    case .egyptian: "Egyptian General Authority of Survey"
    case .ummAlQura: "Umm al-Qura, Makkah"
    case .karachi: "University of Islamic Sciences, Karachi"
    case .northAmerica: "ISNA, North America"
    case .moonsightingCommittee: "Moonsighting Committee"
    case .turkey: "Diyanet, Turkey (approximate)"
    case .tehran: "Institute of Geophysics, Tehran"
    case .dubai: "Dubai"
    case .kuwait: "Kuwait"
    case .qatar: "Qatar"
    case .singapore: "MUIS, Singapore"
    case .malaysia: "JAKIM, Malaysia"
    case .indonesia: "Kemenag, Indonesia"
    case .custom: "Custom angles"
    }
  }

  /// The method commonly followed in a country. Muslim World League where there's no clear one.
  static func recommended(for countryCode: String) -> PrayerMethod {
    switch countryCode {
    case "EG", "SD", "LY", "SY", "LB", "IQ", "JO", "PS": .egyptian
    case "SA", "YE", "BH": .ummAlQura
    case "PK", "IN", "BD", "AF", "LK", "NP": .karachi
    case "US", "CA": .northAmerica
    case "GB", "IE": .moonsightingCommittee
    case "TR": .turkey
    case "IR": .tehran
    case "AE", "OM": .dubai
    case "KW": .kuwait
    case "QA": .qatar
    case "SG": .singapore
    case "MY", "BN": .malaysia
    case "ID": .indonesia
    default: .muslimWorldLeague
    }
  }
}

enum HighLatitude: String, Codable, CaseIterable, Identifiable {
  case automatic, middleOfTheNight, seventhOfTheNight, twilightAngle
  var id: String { rawValue }

  var title: String {
    switch self {
    case .automatic: "Automatic"
    case .middleOfTheNight: "Middle of the night"
    case .seventhOfTheNight: "One seventh of the night"
    case .twilightAngle: "Angle based"
    }
  }

  var rule: HighLatitudeRule? { HighLatitudeRule(rawValue: rawValue) }
}

/// How the user wants prayer times calculated.
struct PrayerOptions: Codable, Equatable {
  var method = PrayerMethod.automatic
  var hanafiAsr = false
  var highLatitude = HighLatitude.automatic
  var customFajrAngle = 18.0
  var customIshaAngle = 17.0
  /// Minutes added to each time, by `Prayer.rawValue`.
  var adjustments = [Int](repeating: 0, count: Prayer.allCases.count)

  func resolvedMethod(for city: City) -> PrayerMethod {
    method == .automatic ? .recommended(for: city.countryCode) : method
  }

  func parameters(for city: City, isRamadan: Bool) -> CalculationParameters {
    var parameters: CalculationParameters
    var extra = PrayerAdjustments()

    switch resolvedMethod(for: city) {
    case .automatic, .muslimWorldLeague: parameters = CalculationMethod.muslimWorldLeague.params
    case .egyptian:
      parameters = CalculationMethod.egyptian.params
      // Egyptian calendars round up to the minute, which replaces Adhan's extra Dhuhr minute.
      parameters.rounding = .up
      extra.dhuhr = -1
    case .ummAlQura:
      parameters = CalculationMethod.ummAlQura.params
      // Isha is two hours after Maghrib in Ramadan instead of 90 minutes.
      if isRamadan { extra.isha = 30 }
    case .karachi: parameters = CalculationMethod.karachi.params
    case .northAmerica: parameters = CalculationMethod.northAmerica.params
    case .moonsightingCommittee: parameters = CalculationMethod.moonsightingCommittee.params
    case .turkey: parameters = CalculationMethod.turkey.params
    case .tehran: parameters = CalculationMethod.tehran.params
    case .dubai: parameters = CalculationMethod.dubai.params
    case .kuwait: parameters = CalculationMethod.kuwait.params
    case .qatar: parameters = CalculationMethod.qatar.params
    case .singapore: parameters = CalculationMethod.singapore.params
    // Adhan 1.5.0 has no presets for these two. The values are from its development version.
    case .malaysia:
      parameters = Self.angles(fajr: 18, isha: 18)
      parameters.rounding = .up
      extra = PrayerAdjustments(sunrise: -1, dhuhr: 1)
    case .indonesia:
      parameters = Self.angles(fajr: 20, isha: 18)
      parameters.maghribAngle = 1
      parameters.rounding = .up
      extra = PrayerAdjustments(fajr: 2, sunrise: -4, dhuhr: 3, asr: 2, maghrib: 2, isha: 2)
    case .custom: parameters = Self.angles(fajr: customFajrAngle, isha: customIshaAngle)
    }

    parameters.madhab = hanafiAsr ? .hanafi : .shafi
    parameters.highLatitudeRule = highLatitude.rule
    parameters.adjustments = PrayerAdjustments(
      fajr: extra.fajr + adjustments[Prayer.fajr.rawValue],
      sunrise: extra.sunrise + adjustments[Prayer.sunrise.rawValue],
      dhuhr: extra.dhuhr + adjustments[Prayer.dhuhr.rawValue],
      asr: extra.asr + adjustments[Prayer.asr.rawValue],
      maghrib: extra.maghrib + adjustments[Prayer.maghrib.rawValue],
      isha: extra.isha + adjustments[Prayer.isha.rawValue])
    return parameters
  }

  private static func angles(fajr: Double, isha: Double) -> CalculationParameters {
    var parameters = CalculationMethod.other.params
    parameters.fajrAngle = fajr
    parameters.ishaAngle = isha
    return parameters
  }
}
