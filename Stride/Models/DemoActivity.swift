import Foundation

#if DEBUG
/// Made-up minute-by-minute movement for the Simulator, which has no Health
/// data. Launch with -RunCheckDemoActivity to fill sessions, Personal bests
/// and the Year in Review. Seeded by the day, so a reload draws the same.
enum DemoActivity {
    static var isOn: Bool {
        ProcessInfo.processInfo.arguments.contains("-RunCheckDemoActivity")
    }

    /// A walk most mornings, jogs on Tuesdays and Thursdays, and runs on
    /// Sundays, Wednesdays and Saturdays that get a little faster through
    /// the year.
    static func bins(from start: Date, to end: Date, calendar: Calendar = .current) -> [ActivityBin] {
        let now = Date.now
        var bins: [ActivityBin] = []
        var day = calendar.startOfDay(for: start)
        while day < end, day <= now {
            var random = DemoRandom(seed: UInt64(day.timeIntervalSince1970) &+ 11)
            let weekday = calendar.component(.weekday, from: day)
            let dayOfYear = Double(calendar.ordinality(of: .day, in: .year, for: day) ?? 1)
            if weekday != 6 {
                add(to: &bins, day: day, hour: 7, minute: 30, minutes: Int.random(in: 25...45, using: &random),
                    speedKmh: Double.random(in: 4.3...4.8, using: &random), cadence: 100...112, random: &random)
            }
            switch weekday {
            case 1, 4, 7:
                add(to: &bins, day: day, hour: 18, minute: 0, minutes: Int.random(in: 24...62, using: &random),
                    speedKmh: Double.random(in: 9.4...10.6, using: &random) + dayOfYear * 0.004,
                    cadence: 160...172, random: &random)
            case 3, 5:
                add(to: &bins, day: day, hour: 17, minute: 30, minutes: Int.random(in: 18...35, using: &random),
                    speedKmh: Double.random(in: 6.2...7.2, using: &random), cadence: 140...150, random: &random)
            default:
                break
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return bins.filter { $0.start >= start && $0.start < end && $0.start <= now }
    }

    /// Daily totals: the demo sessions plus everyday steps around them.
    static func days(from start: Date, to end: Date, calendar: Calendar = .current) -> [HealthDaySummary] {
        let byDay = Dictionary(grouping: bins(from: start, to: end, calendar: calendar)) {
            calendar.startOfDay(for: $0.start)
        }
        let today = calendar.startOfDay(for: .now)
        var days: [HealthDaySummary] = []
        var day = calendar.startOfDay(for: start)
        while day < end {
            var random = DemoRandom(seed: UInt64(day.timeIntervalSince1970) &+ 23)
            let bins = byDay[day] ?? []
            let everyday = day > today ? 0 : Int.random(in: 2_500...6_500, using: &random)
            let steps = everyday + Int(bins.reduce(0) { $0 + $1.steps })
            days.append(HealthDaySummary(
                date: day,
                steps: day > today ? 0 : steps,
                distanceMeters: day > today ? 0 : Double(everyday) * 0.72 + bins.reduce(0) { $0 + $1.distanceMeters },
                calories: day > today ? 0 : 140 + bins.reduce(0) { $0 + $1.calories },
                exerciseSeconds: Double(bins.count) * ActivityBin.length
            ))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return days
    }

    private static func add(
        to bins: inout [ActivityBin],
        day: Date,
        hour: Int,
        minute: Int,
        minutes: Int,
        speedKmh: Double,
        cadence: ClosedRange<Double>,
        random: inout DemoRandom
    ) {
        let start = day.addingTimeInterval(Double(hour * 3600 + minute * 60))
        for index in 0..<minutes {
            let speed = max(3, speedKmh + Double.random(in: -0.4...0.4, using: &random))
            let metersPerSecond = speed / 3.6
            bins.append(ActivityBin(
                start: start.addingTimeInterval(Double(index) * ActivityBin.length),
                steps: Double.random(in: cadence, using: &random).rounded(),
                distanceMeters: metersPerSecond * ActivityBin.length,
                calories: speed * 0.9,
                speedMetersPerSecond: metersPerSecond
            ))
        }
    }
}
#endif
