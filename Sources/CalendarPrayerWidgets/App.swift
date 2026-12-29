import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let settings: WidgetSettings
  private let time = TimeModel()
  private var windows: WidgetWindows?
  private var prayerSound: PrayerSound?
  private lazy var settingsWindow = SettingsWindow(time: time, settings: settings)

  override init() {
    WidgetSettings.importLegacy(into: .standard) { UserDefaults(suiteName: $0.legacyDomain) }
    settings = WidgetSettings()
    super.init()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    time.start()
    windows = WidgetWindows(time: time, settings: settings) { [weak self] in self?.openSettings() }
    prayerSound = PrayerSound(time: time, settings: settings)
    if settings.isFirstLaunch { openSettings() }
  }

  func openSettings() {
    settingsWindow.show()
  }

  /// Opening the app again shows the settings, in case the menu bar icon has no
  /// room to show, and brings the widgets back if they're all hidden.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    if settings.visible.isEmpty {
      for kind in WidgetKind.allCases { settings.setVisible(true, kind) }
    }
    openSettings()
    return false
  }
}

struct WidgetsApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

  var body: some Scene {
    MenuBarExtra("Calendar & Prayer Widgets", systemImage: "calendar.badge.clock") {
      SettingsMenu(settings: delegate.settings, openSettings: delegate.openSettings)
    }
  }
}

@main
enum Main {
  @MainActor
  static func main() {
    let arguments = CommandLine.arguments
    for (argument, enabled) in [
      ("--enable-launch-at-login", true), ("--disable-launch-at-login", false),
    ] where arguments.contains(argument) {
      let succeeded = WidgetSettings().setLaunchAtLogin(enabled)
      print("Launch at Login: \(succeeded ? (enabled ? "on" : "off") : "failed")")
      exit(succeeded ? 0 : 1)
    }
    if let i = arguments.firstIndex(of: "--snapshot"), i + 1 < arguments.count {
      snapshot(to: arguments[i + 1])
      return
    }
    if let i = arguments.firstIndex(of: "--snapshot-settings"), i + 1 < arguments.count {
      let search = i + 2 < arguments.count ? arguments[i + 2] : ""
      SettingsWindow(time: TimeModel(), settings: WidgetSettings(), search: search)
        .snapshot(to: arguments[i + 1])
      return
    }
    WidgetsApp.main()
  }

  /// Renders all three cards to a PNG, for checking the design.
  @MainActor
  private static func snapshot(to path: String) {
    let time = TimeModel()
    let settings = WidgetSettings()
    let renderer = ImageRenderer(
      content: VStack(spacing: 16) {
        ForEach(WidgetKind.allCases) {
          WidgetView(kind: $0, time: time, settings: settings, openSettings: {})
        }
      }
      .padding(30)
      .background(
        LinearGradient(
          colors: [
            Color(red: 0.16, green: 0.24, blue: 0.45), Color(red: 0.72, green: 0.42, blue: 0.42),
          ],
          startPoint: .top, endPoint: .bottom)))
    renderer.scale = 2
    guard let tiff = renderer.nsImage?.tiffRepresentation,
      let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:])
    else { return }
    try? png.write(to: URL(fileURLWithPath: path))
  }
}
