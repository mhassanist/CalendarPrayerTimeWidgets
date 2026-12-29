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

/// What the user chose: visible widgets, prayer city and launch at login.
@MainActor
final class WidgetSettings: ObservableObject {
  static let cityKey = "selectedCity"
  private let defaults: UserDefaults

  @Published private(set) var visible: Set<WidgetKind>
  @Published var city: City {
    didSet { defaults.set(city.name, forKey: Self.cityKey) }
  }
  @Published private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    visible = Set(
      WidgetKind.allCases.filter { defaults.object(forKey: $0.visibilityKey) as? Bool ?? true })
    let saved = defaults.string(forKey: Self.cityKey)
    city = egyptianCities.first { $0.name == saved } ?? egyptianCities[0]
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
      let keys = kind == .prayer ? [kind.frameKey, cityKey] : [kind.frameKey]
      for key in keys where defaults.string(forKey: key) == nil {
        if let value = old.string(forKey: key) { defaults.set(value, forKey: key) }
      }
    }
  }
}
