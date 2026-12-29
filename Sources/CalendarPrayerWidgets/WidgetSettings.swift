import Foundation
import ServiceManagement

enum WidgetKind: String, CaseIterable, Identifiable {
  case prayer, clock, calendar
  var id: String { rawValue }

  var title: String {
    switch self {
    case .prayer: "Prayer Times"
    case .clock: "Clock"
    case .calendar: "Calendar"
    }
  }

  var visibilityKey: String { "show.\(rawValue)" }
  /// Same name the old separate apps used, so their saved positions can be copied as is.
  var frameName: String { "\(rawValue.capitalized)Widget" }
  var frameKey: String { "NSWindow Frame \(frameName)" }
  var legacyDomain: String { "local.\(rawValue)widget" }
}

/// What the user chose: visible widgets, city, prayer calculation and launch at login.
@MainActor
final class WidgetSettings: ObservableObject {
  /// Version 1.0 saved only the name of one of its Egyptian cities.
  static let legacyCityKey = "selectedCity"
  private static let cityKey = "city"
  private static let prayerOptionsKey = "prayerOptions"
  private static let soonMinutesKey = "soonMinutes"
  private static let playsSoundKey = "playsSound"
  private let defaults: UserDefaults

  @Published private(set) var visible: Set<WidgetKind>
  @Published var city: City {
    didSet { save(city, Self.cityKey) }
  }
  @Published var prayerOptions: PrayerOptions {
    didSet { save(prayerOptions, Self.prayerOptionsKey) }
  }
  /// The countdown turns red this many minutes before a prayer. Zero means never.
  @Published var soonMinutes: Int {
    didSet { defaults.set(soonMinutes, forKey: Self.soonMinutesKey) }
  }
  @Published var playsSound: Bool {
    didSet { defaults.set(playsSound, forKey: Self.playsSoundKey) }
  }
  /// True when the city was only guessed, so the user should get to check it.
  let isFirstLaunch: Bool
  @Published private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled

  init(
    defaults: UserDefaults = .standard,
    guessCity: () -> City = {
      CityStore.shared.guess(
        timeZoneID: TimeZone.current.identifier,
        regionCode: Locale.current.region?.identifier)
    }
  ) {
    self.defaults = defaults
    visible = Set(
      WidgetKind.allCases.filter { defaults.object(forKey: $0.visibilityKey) as? Bool ?? true })
    prayerOptions = Self.load(Self.prayerOptionsKey, from: defaults) ?? PrayerOptions()
    soonMinutes = defaults.object(forKey: Self.soonMinutesKey) as? Int ?? 30
    playsSound = defaults.bool(forKey: Self.playsSoundKey)

    let saved: City? = Self.load(Self.cityKey, from: defaults)
    let previous = saved ?? Self.legacyCity(in: defaults)
    isFirstLaunch = previous == nil
    city = previous ?? guessCity()
    if saved == nil { save(city, Self.cityKey) }
  }

  /// The city version 1.0 was showing, or nil if it was never used on this Mac.
  private static func legacyCity(in defaults: UserDefaults) -> City? {
    if let name = defaults.string(forKey: legacyCityKey) {
      return LegacyCities.all.first { $0.name == name } ?? LegacyCities.cairo
    }
    // It showed Cairo until another city was picked, and saved only the cards' positions.
    let wasUsed = WidgetKind.allCases.contains { defaults.string(forKey: $0.frameKey) != nil }
    return wasUsed ? LegacyCities.cairo : nil
  }

  private static func load<Value: Decodable>(_ key: String, from defaults: UserDefaults) -> Value? {
    defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
  }

  private func save<Value: Encodable>(_ value: Value, _ key: String) {
    defaults.set(try? JSONEncoder().encode(value), forKey: key)
  }

  func setVisible(_ isVisible: Bool, _ kind: WidgetKind) {
    defaults.set(isVisible, forKey: kind.visibilityKey)
    if isVisible {
      visible.insert(kind)
    } else {
      visible.remove(kind)
    }
  }

  @discardableResult
  func setLaunchAtLogin(_ enabled: Bool) -> Bool {
    do {
      if enabled {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch {
      NSLog("Could not change Launch at Login: \(error.localizedDescription)")
    }
    launchAtLogin = SMAppService.mainApp.status == .enabled
    return launchAtLogin == enabled
  }

  /// Copies positions and city from the old separate apps, without replacing newer values.
  static func importLegacy(
    into defaults: UserDefaults, legacy: (WidgetKind) -> UserDefaults?
  ) {
    for kind in WidgetKind.allCases {
      guard let old = legacy(kind) else { continue }
      let keys = kind == .prayer ? [kind.frameKey, legacyCityKey] : [kind.frameKey]
      for key in keys where defaults.string(forKey: key) == nil {
        if let value = old.string(forKey: key) { defaults.set(value, forKey: key) }
      }
    }
  }
}
