import AppKit
import Combine

extension Bundle {
  /// The installed app keeps files in its own resources; tests use the package's bundle.
  static func appResource(_ name: String, _ fileExtension: String) -> URL? {
    if let url = main.url(forResource: name, withExtension: fileExtension) { return url }
    #if SWIFT_PACKAGE
      return module.url(forResource: name, withExtension: fileExtension)
    #else
      return nil
    #endif
  }
}

/// Plays a soft sound when a prayer time arrives, if the user turned it on.
@MainActor
final class PrayerSound {
  private static let sound = Bundle.appResource("chime", "m4a").flatMap {
    NSSound(contentsOf: $0, byReference: true)
  }

  private var subscriptions: Set<AnyCancellable> = []
  private var activity: NSObjectProtocol?

  init(
    time: TimeModel, settings: WidgetSettings,
    play: @escaping @MainActor () -> Void = PrayerSound.play
  ) {
    var previous = time.now
    time.$now.dropFirst().sink { now in
      MainActor.assumeIsolated {
        defer { previous = now }
        guard settings.playsSound,
          Self.prayerArrived(
            since: previous, now: now, city: settings.city, options: settings.prayerOptions) != nil
        else { return }
        play()
      }
    }
    .store(in: &subscriptions)

    settings.$playsSound.sink { [weak self] isOn in
      MainActor.assumeIsolated { self?.keepOnTime(isOn) }
    }
    .store(in: &subscriptions)
  }

  static func play() {
    sound?.stop()
    sound?.play()
  }

  /// The prayer whose time came since the last check. Sunrise isn't a prayer, and
  /// anything over two minutes old is skipped, such as after the Mac wakes up.
  static func prayerArrived(
    since previous: Date, now: Date, city: City, options: PrayerOptions
  ) -> Prayer? {
    let start = max(previous, now.addingTimeInterval(-120))
    guard start < now else { return nil }
    let next = PrayerSchedule(now: start, city: city, options: options).next
    return next.date <= now && next.prayer != .sunrise ? next.prayer : nil
  }

  /// Stops macOS from slowing the app's timer while its cards are covered.
  /// The Mac can still go to sleep.
  private func keepOnTime(_ isOn: Bool) {
    if isOn, activity == nil {
      activity = ProcessInfo.processInfo.beginActivity(
        options: .userInitiatedAllowingIdleSystemSleep, reason: "Playing a sound at prayer times")
    } else if !isOn, let current = activity {
      ProcessInfo.processInfo.endActivity(current)
      activity = nil
    }
  }
}
