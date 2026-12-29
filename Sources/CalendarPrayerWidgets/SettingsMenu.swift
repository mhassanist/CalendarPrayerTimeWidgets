import SwiftUI

/// Shared by the menu bar icon and each widget's right-click menu.
struct SettingsMenu: View {
  @ObservedObject var settings: WidgetSettings
  let openSettings: () -> Void

  var body: some View {
    WidgetToggles(settings: settings)
    Divider()
    Button("Settings…", action: openSettings)
    Divider()
    Button("Quit") { NSApp.terminate(nil) }
  }
}

struct WidgetToggles: View {
  @ObservedObject var settings: WidgetSettings

  var body: some View {
    ForEach(WidgetKind.allCases) { kind in
      Toggle(
        kind.title,
        isOn: Binding(
          get: { settings.visible.contains(kind) },
          set: { settings.setVisible($0, kind) }))
    }
  }
}
