import Foundation

struct CalendarDay: Identifiable {
  let date: Date
  let number: Int
  let isInMonth: Bool
  let isToday: Bool
  var id: Date { date }
}

/// The month containing `now`. Always six weeks, so the card keeps the same height.
struct MonthGrid {
  let weekdayNames: [String]
  let weeks: [[CalendarDay]]

  init(
    now: Date, firstWeekday: Int = Calendar.current.firstWeekday, timeZone: TimeZone = .current
  ) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone

    let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    weekdayNames = Array(names[(firstWeekday - 1)...] + names[..<(firstWeekday - 1)])

    guard let month = calendar.dateInterval(of: .month, for: now) else {
      weeks = []
      return
    }
    let leading = (calendar.component(.weekday, from: month.start) - firstWeekday + 7) % 7
    weeks = (0..<6).map { week in
      (0..<7).compactMap { weekday in
        let offset = week * 7 + weekday - leading
        guard let date = calendar.date(byAdding: .day, value: offset, to: month.start) else {
          return nil
        }
        return CalendarDay(
          date: date,
          number: calendar.component(.day, from: date),
          isInMonth: calendar.isDate(date, equalTo: now, toGranularity: .month),
          isToday: calendar.isDate(date, inSameDayAs: now))
      }
    }
  }
}
