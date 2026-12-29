import SwiftUI

/// Shared by the menu bar icon and each widget's right-click menu.
struct SettingsMenu: View {
  @ObservedObject var settings: WidgetSettings

  var body: some View {
    ForEach(WidgetKind.allCases) { kind in
      Toggle(
        kind.title,
        isOn: Binding(
          get: { settings.visible.contains(kind) },
          set: { settings.setVisible($0, kind) }))
    }
    Divider()
    Picker("Prayer City", selection: $settings.city) {
      ForEach(egyptianCities) { Text($0.name).tag($0) }
    }
    .pickerStyle(.menu)
    Toggle(
      "Launch at Login",
      isOn: Binding(
        get: { settings.launchAtLogin },
        set: { settings.setLaunchAtLogin($0) }))
    Divider()
    Button("Quit") { NSApp.terminate(nil) }
  }
}
