import SwiftUI

enum Palette {
  // Bright tones that stay readable on the dark card.
  static let red = Color(red: 1.0, green: 0.36, blue: 0.33)
  static let orange = Color(red: 1.0, green: 0.62, blue: 0.2)
}

extension View {
  /// The dark rounded card all widgets share.
  func widgetCard() -> some View {
    frame(width: 330)
      .background {
        ZStack {
          Rectangle().fill(.ultraThinMaterial)
          Color(white: 0.11).opacity(0.85)
        }
      }
      .environment(\.colorScheme, .dark)
      .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
  }

  func cardTitle() -> some View {
    font(.system(size: 12, weight: .semibold)).tracking(1.5)
  }
}

struct WidgetView: View {
  let kind: WidgetKind
  @ObservedObject var time: TimeModel
  @ObservedObject var settings: WidgetSettings
  let openSettings: () -> Void

  var body: some View {
    card
      .widgetCard()
      .contextMenu {
        Button("Hide This Widget") { settings.setVisible(false, kind) }
        Divider()
        SettingsMenu(settings: settings, openSettings: openSettings)
      }
  }

  @ViewBuilder private var card: some View {
    switch kind {
    case .prayer:
      PrayerCard(
        schedule: PrayerSchedule(
          now: time.now, city: settings.city, options: settings.prayerOptions),
        soonMinutes: settings.soonMinutes)
    case .clock: ClockCard(now: time.now)
    case .calendar: CalendarCard(now: time.now)
    }
  }
}

struct PrayerCard: View {
  let schedule: PrayerSchedule
  let soonMinutes: Int

  var body: some View {
    let next = schedule.next
    VStack(spacing: 0) {
      HStack(spacing: 8) {
        Text(next.prayer.english.uppercased()).cardTitle()
        Text("·")
        // No tracking on Arabic: it breaks the letter joins.
        Text(next.prayer.arabic)
          .font(.custom("Cairo-Regular_Bold", size: 14))
      }
      .foregroundStyle(.white.opacity(0.6))
      .padding(.top, 16)

      // The countdown leads, so the card isn't mistaken for a clock.
      // It turns red shortly before the prayer.
      Text(schedule.countdown)
        .font(.system(size: 52, weight: .light))
        .monospacedDigit()
        .tracking(-1)
        .foregroundStyle(schedule.isSoon(within: soonMinutes) ? Palette.red : Palette.orange)
        .padding(.top, 8)

      Text(
        "at \(schedule.timeText(next.date)) \(schedule.periodText(next.date)) · \(schedule.city.name)"
      )
      .lineLimit(1)
      .padding(.horizontal, 16)
      .font(.system(size: 15, weight: .medium))
      .monospacedDigit()
      .foregroundStyle(.white.opacity(0.8))
      .padding(.top, 2)

      HStack(spacing: 0) {
        ForEach(schedule.today) { item in
          let isNext = item.prayer == next.prayer
          VStack(spacing: 2) {
            Text(item.prayer.english)
              .font(.system(size: 9, weight: .medium))
            Text(schedule.timeText(item.date))
              .font(.system(size: 13, weight: isNext ? .semibold : .regular))
              .monospacedDigit()
          }
          .foregroundStyle(.white.opacity(isNext ? 1 : 0.5))
          .frame(maxWidth: .infinity)
        }
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 14)
    }
  }
}

struct ClockCard: View {
  let now: Date

  var body: some View {
    VStack(spacing: 0) {
      Text(now.text("EEEE · d MMMM").uppercased())
        .cardTitle()
        .foregroundStyle(.white.opacity(0.6))
        .padding(.top, 16)

      HStack(alignment: .firstTextBaseline, spacing: 8) {
        Text(now.text("h:mm"))
          .font(.system(size: 80, weight: .ultraLight))
          .monospacedDigit()
          .tracking(-2)
          .foregroundStyle(.white)
        Text(now.text("a"))
          .font(.system(size: 20, weight: .medium))
          .foregroundStyle(.white.opacity(0.6))
      }
      .lineLimit(1)
      .padding(.top, -4)
      .padding(.bottom, 8)
    }
  }
}

struct CalendarCard: View {
  let now: Date

  var body: some View {
    let grid = MonthGrid(now: now)
    VStack(spacing: 0) {
      Text(now.text("MMMM yyyy").uppercased())
        .cardTitle()
        .foregroundStyle(.white.opacity(0.6))
        .padding(.top, 16)
        .padding(.bottom, 12)

      HStack(spacing: 0) {
        ForEach(grid.weekdayNames, id: \.self) { name in
          Text(name)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(.white.opacity(0.5))
            .frame(maxWidth: .infinity)
        }
      }
      .padding(.bottom, 4)

      ForEach(Array(grid.weeks.enumerated()), id: \.offset) { _, week in
        HStack(spacing: 0) {
          ForEach(week) { day in
            Text("\(day.number)")
              .font(.system(size: 13, weight: day.isToday ? .bold : .regular))
              .monospacedDigit()
              .foregroundStyle(day.isToday ? .black : .white.opacity(day.isInMonth ? 0.9 : 0.25))
              .frame(width: 26, height: 26)
              .background(Circle().fill(day.isToday ? Palette.orange : .clear))
              .frame(maxWidth: .infinity)
          }
        }
      }
    }
    .padding(.horizontal, 12)
    .padding(.bottom, 12)
  }
}
