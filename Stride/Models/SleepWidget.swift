import Foundation

/// Sleep as a Home Screen widget mode. Daily is last night against the
/// sleep goal; Weekly and Monthly are the average night so far in that
/// period. The strip shows the last 7 nights.
enum SleepWidget {
    static let tabRaw = "sleep"

    static func mode(
        nights: [Date: SleepNight],
        goalHours: Double,
        today: Date,
        weekStart: Date,
        monthStart: Date,
        weekDays: [Date],
        title: String,
        symbol: String,
        weekdayLabel: (Date) -> String,
        dayKey: (Date) -> String,
        calendar: Calendar = .current
    ) -> WidgetModeProgress {
        let goal = goalHours * 3600
        let goalText = Formatters.sleepDuration(goal)
        let today = calendar.startOfDay(for: today)

        func asleep(on day: Date) -> TimeInterval? {
            nights[calendar.startOfDay(for: day)]?.asleep
        }

        func stats(_ seconds: TimeInterval?, average: Bool) -> WidgetPeriodStats {
            guard let seconds, goal > 0 else {
                return WidgetPeriodStats(
                    valueText: String(localized: "No sleep recorded"),
                    shortValue: "—",
                    progress: 0,
                    goalMet: false
                )
            }
            let value = Formatters.sleepDuration(seconds)
            return WidgetPeriodStats(
                valueText: average
                    ? String(localized: "\(value) a night of \(goalText)")
                    : String(localized: "\(value) of \(goalText)"),
                shortValue: value,
                progress: min(max(seconds / goal, 0), 1.5),
                goalMet: seconds >= goal - 60
            )
        }

        func averageAsleep(from start: Date) -> TimeInterval? {
            let values = nights
                .filter { $0.key >= calendar.startOfDay(for: start) && $0.key <= today }
                .map(\.value.asleep)
            guard !values.isEmpty else { return nil }
            return values.reduce(0, +) / Double(values.count)
        }

        let week = weekDays.map { day in
            let seconds = asleep(on: day) ?? 0
            let progress = goal > 0 ? min(seconds / goal, 1.5) : 0
            return WidgetDayProgress(
                dayKey: dayKey(day),
                weekday: weekdayLabel(day),
                progress: progress,
                goalMet: seconds > 0 && seconds >= goal - 60
            )
        }

        return WidgetModeProgress(
            tabRaw: tabRaw,
            title: title,
            symbol: symbol,
            colorName: "sleep",
            daily: stats(asleep(on: today), average: false),
            weekly: stats(averageAsleep(from: weekStart), average: true),
            monthly: stats(averageAsleep(from: monthStart), average: true),
            week: week
        )
    }
}
