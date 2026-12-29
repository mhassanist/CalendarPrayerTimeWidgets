import AppKit
import SwiftUI

@MainActor
final class SettingsWindow {
  private let window: NSWindow

  init(time: TimeModel, settings: WidgetSettings, search: String = "") {
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 500, height: 760),
      styleMask: [.titled, .closable, .resizable],
      backing: .buffered,
      defer: false)
    window.title = "Settings"
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(
      rootView: SettingsView(time: time, settings: settings, search: search))
    window.contentMinSize = NSSize(width: 440, height: 400)
    window.center()
  }

  func show() {
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  /// Draws the window's contents to a PNG without showing it, for checking the design.
  func snapshot(to path: String) {
    guard let view = window.contentView else { return }
    window.setContentSize(NSSize(width: 500, height: 1130))
    // Gives the city search time to finish.
    RunLoop.main.run(until: Date().addingTimeInterval(2))
    view.layoutSubtreeIfNeeded()
    // Twice the size in points, for a sharp image whatever screen is attached.
    guard
      let image = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width * 2),
        pixelsHigh: Int(view.bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
        bitsPerPixel: 0)
    else { return }
    image.size = view.bounds.size
    view.cacheDisplay(in: view.bounds, to: image)
    try? image.representation(using: .png, properties: [:])?
      .write(to: URL(fileURLWithPath: path))
  }
}

struct SettingsView: View {
  @ObservedObject var time: TimeModel
  @ObservedObject var settings: WidgetSettings
  @State var search = ""
  @State private var results: [City] = []
  @State private var hasSearched = false

  var body: some View {
    Form {
      locationSection
      Section("Show widgets") {
        WidgetToggles(settings: settings)
      }
      methodSection
      timesSection
      reminderSection
      Section("General") {
        Toggle(
          "Launch at Login",
          isOn: Binding(
            get: { settings.launchAtLogin },
            set: { settings.setLaunchAtLogin($0) }))
      }
      Section {
      } footer: {
        Text("Calculations by Adhan. Cities from GeoNames (CC BY 4.0).")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .task(id: search) { await updateResults() }
  }

  private var locationSection: some View {
    Section("Location") {
      LabeledContent("City", value: settings.city.fullName)
      HStack {
        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
        TextField("Search", text: $search, prompt: Text("Search for any city"))
          .labelsHidden()
          .multilineTextAlignment(.leading)
          .textFieldStyle(.roundedBorder)
      }
      if hasSearched && results.isEmpty {
        Text("No match. Try the nearest larger town.")
          .foregroundStyle(.secondary)
      }
      ForEach(results) { city in
        Button {
          settings.city = city
          search = ""
        } label: {
          HStack {
            Text(city.fullName)
            Spacer()
            if city.id == settings.city.id { Image(systemName: "checkmark") }
          }
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
      }
    }
  }

  private var methodSection: some View {
    Section("Calculation") {
      Picker("Method", selection: $settings.prayerOptions.method) {
        ForEach(PrayerMethod.allCases) { Text($0.title).tag($0) }
      }
      if settings.prayerOptions.method == .automatic {
        LabeledContent(
          "Used in \(settings.city.country)",
          value: settings.prayerOptions.resolvedMethod(for: settings.city).title)
      }
      if settings.prayerOptions.method == .custom {
        angleStepper("Fajr angle", $settings.prayerOptions.customFajrAngle)
        angleStepper("Isha angle", $settings.prayerOptions.customIshaAngle)
      }
      Picker("Asr", selection: $settings.prayerOptions.hanafiAsr) {
        Text("Standard (Shafi'i, Maliki, Hanbali)").tag(false)
        Text("Hanafi (later)").tag(true)
      }
      Picker("Far from the equator", selection: $settings.prayerOptions.highLatitude) {
        ForEach(HighLatitude.allCases) { Text($0.title).tag($0) }
      }
    }
  }

  private var timesSection: some View {
    let schedule = PrayerSchedule(
      now: time.now, city: settings.city, options: settings.prayerOptions)
    return Section {
      ForEach(schedule.today) { item in
        let minutes = $settings.prayerOptions.adjustments[item.prayer.rawValue]
        LabeledContent(item.prayer.english) {
          Text("\(schedule.timeText(item.date)) \(schedule.periodText(item.date))")
            .monospacedDigit()
            .foregroundStyle(.primary)
          Stepper(value: minutes, in: -60...60) {
            Text("\(minutes.wrappedValue, format: .number.sign(strategy: .always())) min")
              .monospacedDigit()
              .frame(width: 64, alignment: .trailing)
          }
        }
      }
    } header: {
      Text("Today's times")
    } footer: {
      Text("Use the arrows to match your local mosque.")
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
  }

  private var reminderSection: some View {
    Section("Before and at prayer time") {
      Stepper(value: $settings.soonMinutes, in: 0...120, step: 5) {
        LabeledContent(
          "Turn the countdown red",
          value: settings.soonMinutes == 0 ? "Never" : "\(settings.soonMinutes) min before")
      }
      Toggle("Play a soft sound at prayer time", isOn: $settings.playsSound)
      if settings.playsSound {
        LabeledContent("Sound") {
          Button("Listen") { PrayerSound.play() }
        }
      }
    }
  }

  private func angleStepper(_ title: String, _ angle: Binding<Double>) -> some View {
    Stepper(value: angle, in: 10...25, step: 0.5) {
      LabeledContent(title, value: "\(angle.wrappedValue.formatted())°")
    }
  }

  private func updateResults() async {
    let query = search
    guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
      results = []
      hasSearched = false
      return
    }
    let worker = Task.detached(priority: .userInitiated) {
      CityStore.shared.search(query, limit: 8)
    }
    let found = await withTaskCancellationHandler {
      await worker.value
    } onCancel: {
      worker.cancel()
    }
    guard !Task.isCancelled else { return }
    results = found
    hasSearched = true
  }
}
