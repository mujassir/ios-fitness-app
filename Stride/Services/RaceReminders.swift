import Foundation
import UserNotifications

/// Which race reminders are on, saved with the race.
struct RaceReminderSettings: Codable, Equatable, Sendable {
    var trainingDays = true
    var stages = true
    var raceDay = true
    /// When training reminders arrive, in minutes after midnight.
    var trainingMinutes = 17 * 60
    /// When the race morning reminder arrives.
    var raceMorningMinutes = 5 * 60

    var isAnyOn: Bool { trainingDays || stages || raceDay }
}

/// Local notifications for the race's training plan. Nothing leaves the
/// iPhone, and permission is only asked for when reminders are turned on.
enum RaceReminders {
    struct Reminder: Equatable {
        let id: String
        let title: String
        let body: String
        let date: Date
    }

    /// iOS keeps at most 64 waiting notifications. Launching tops them up.
    static let limit = 60

    /// Every reminder still to come, soonest first. The race's own two are
    /// always kept when a long plan has more than the limit.
    static func schedule(
        for race: RaceGoal,
        metric: Bool,
        now: Date = .now,
        calendar: Calendar = StatsPeriod.sundayCalendar
    ) -> [Reminder] {
        guard let settings = race.reminders else { return [] }
        let raceDay = calendar.startOfDay(for: race.date)
        func at(_ day: Date, _ minutes: Int) -> Date {
            calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day) ?? day
        }

        var training: [Reminder] = []
        if let plan = race.plan {
            var lastStage: TrainingPlan.Stage?
            for week in plan.weeks(raceDate: race.date, raceMeters: race.meters, calendar: calendar) {
                if settings.stages, let lastStage, lastStage != week.stage {
                    training.append(Reminder(
                        id: "race.stage.\(week.stage.rawValue)",
                        title: String(localized: "New stage: \(week.stage.title)", comment: "Notification title, e.g. New stage: Taper"),
                        body: week.stage.detail,
                        date: at(week.start, 9 * 60)
                    ))
                }
                lastStage = week.stage
                guard settings.trainingDays else { continue }
                for weekday in plan.runDays {
                    guard let day = calendar.date(byAdding: .day, value: weekday - 1, to: week.start),
                          // The day before the race is for resting.
                          (calendar.dateComponents([.day], from: day, to: raceDay).day ?? 0) > 1 else { continue }
                    let isLong = weekday == plan.longRunDay && week.longRunMeters > 0
                    training.append(Reminder(
                        id: "race.run.\(Int(day.timeIntervalSince1970))",
                        title: isLong ? String(localized: "Long run today") : String(localized: "Run today"),
                        body: isLong
                            ? String(localized: "Your plan has about \(Formatters.plannedDistance(week.longRunMeters, metric: metric)) for this week's long run. Take it easy.")
                            : String(localized: "This week's target is \(Formatters.plannedDistance(week.targetMeters, metric: metric)) in total."),
                        date: at(day, settings.trainingMinutes)
                    ))
                }
            }
        }

        var raceReminders: [Reminder] = []
        if settings.raceDay {
            let title = race.title(metric: metric)
            if let eve = calendar.date(byAdding: .day, value: -1, to: raceDay) {
                raceReminders.append(Reminder(
                    id: "race.eve",
                    title: String(localized: "\(title) is tomorrow", comment: "Notification title the day before a race"),
                    body: String(localized: "Lay out your kit and race number, check your start time, and sleep early."),
                    date: at(eve, 18 * 60)
                ))
            }
            raceReminders.append(Reminder(
                id: "race.morning",
                title: String(localized: "\(title) is today", comment: "Race countdown on race day"),
                body: String(localized: "Start slower than you feel like, and enjoy it. Good luck!"),
                date: at(raceDay, settings.raceMorningMinutes)
            ))
        }

        let coming = raceReminders.filter { $0.date > now }
        let next = training.filter { $0.date > now }.sorted { $0.date < $1.date }.prefix(limit - coming.count)
        return (Array(next) + coming).sorted { $0.date < $1.date }
    }

    /// Replaces what's waiting with the race's reminders. These are the app's
    /// only notifications, so all of them can go first.
    static func sync(_ race: RaceGoal?, metric: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard let race else { return }
        let calendar = Calendar(identifier: .gregorian)
        for reminder in schedule(for: race, metric: metric) {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            var when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            when.calendar = calendar
            center.add(UNNotificationRequest(
                identifier: reminder.id,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            ))
        }
    }

    /// Asks the first time; after that returns the answer already given.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }
}
