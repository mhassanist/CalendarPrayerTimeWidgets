import Foundation

struct City: Codable, Hashable, Identifiable {
  let id: Int
  let name: String
  let region: String
  let countryCode: String
  let latitude: Double
  let longitude: Double
  let timeZoneID: String

  var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

  var country: String {
    Locale(identifier: "en_US").localizedString(forRegionCode: countryCode) ?? countryCode
  }

  /// "London, England, United Kingdom", without repeating a region named after the city.
  var fullName: String {
    [name, region == name ? "" : region, country].filter { !$0.isEmpty }.joined(separator: ", ")
  }

  static let mecca = City(
    id: 104515, name: "Makkah", region: "Mecca Region", countryCode: "SA",
    latitude: 21.42664, longitude: 39.82563, timeZoneID: "Asia/Riyadh")
}

/// Cities offered by version 1.0, kept with their exact coordinates so that
/// updating doesn't change anyone's prayer times.
enum LegacyCities {
  static let cairo = city("Cairo", 30.0444, 31.2357)

  static let all: [City] = [
    cairo,
    city("Giza", 30.0131, 31.2089),
    city("Alexandria", 31.2001, 29.9187),
    city("Port Said", 31.2653, 32.3019),
    city("Suez", 29.9668, 32.5498),
    city("Mansoura", 31.0409, 31.3785),
    city("Tanta", 30.7865, 31.0004),
    city("Ismailia", 30.5965, 32.2715),
    city("Asyut", 27.1783, 31.1859),
    city("Luxor", 25.6872, 32.6396),
    city("Aswan", 24.0889, 32.8998),
    city("Hurghada", 27.2579, 33.8116),
    city("Sharm El Sheikh", 27.9158, 34.3300),
  ]

  private static func city(_ name: String, _ latitude: Double, _ longitude: Double) -> City {
    City(
      id: 0, name: name, region: "", countryCode: "EG",
      latitude: latitude, longitude: longitude, timeZoneID: "Africa/Cairo")
  }
}
