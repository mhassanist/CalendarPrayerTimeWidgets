import AppKit

/// The current time shared by all widgets. Ticks on minute boundaries.
@MainActor
final class TimeModel: ObservableObject {
  @Published private(set) var now: Date
  private var timer: Timer?

  init(now: Date = Date()) {
    self.now = now
  }

  /// Starts ticking, and refreshes whenever the time or region can jump.
  func start() {
    tick()
    let refresh: @Sendable (Notification) -> Void = { [weak self] _ in
      Task { @MainActor in
        NSTimeZone.resetSystemTimeZone()
        self?.tick()
      }
    }
    let center = NotificationCenter.default
    for name in [
      Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange,
      NSLocale.currentLocaleDidChangeNotification,
    ] {
      center.addObserver(forName: name, object: nil, queue: .main, using: refresh)
    }
    NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: refresh)
  }

  func set(_ date: Date) {
    now = date
  }

  private func tick() {
    set(Date())
    timer?.invalidate()
    let timer = Timer(fire: Self.nextMinute(after: now), interval: 0, repeats: false) {
      [weak self] _ in
      Task { @MainActor in self?.tick() }
    }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
  }

  nonisolated static func nextMinute(after date: Date) -> Date {
    let minute = (date.timeIntervalSinceReferenceDate / 60).rounded(.down) + 1
    return Date(timeIntervalSinceReferenceDate: minute * 60)
  }
}

extension Date {
  /// English text in a fixed format, whatever the Mac's language.
  func text(_ format: String, timeZone: TimeZone = .current) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = timeZone
    formatter.dateFormat = format
    return formatter.string(from: self)
  }
}
