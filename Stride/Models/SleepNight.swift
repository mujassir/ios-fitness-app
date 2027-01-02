import Foundation

/// A sleep stage as Apple Health records it. `asleep` is sleep without
/// stages (older Watches, iPhone sleep schedule, other apps).
enum SleepStage: Int, CaseIterable, Identifiable, Comparable, Sendable {
    case awake
    case rem
    case core
    case deep
    case asleep
    case inBed

    var id: Int { rawValue }

    static func < (lhs: SleepStage, rhs: SleepStage) -> Bool { lhs.rawValue < rhs.rawValue }

    var title: String {
        switch self {
        case .awake: String(localized: "Awake", comment: "Sleep stage")
        case .rem: String(localized: "REM", comment: "Sleep stage")
        case .core: String(localized: "Core", comment: "Sleep stage")
        case .deep: String(localized: "Deep", comment: "Sleep stage")
        case .asleep: String(localized: "Asleep", comment: "Sleep without stages")
        case .inBed: String(localized: "In Bed", comment: "Sleep stage")
        }
    }

    var isAsleep: Bool {
        switch self {
        case .rem, .core, .deep, .asleep: true
        case .awake, .inBed: false
        }
    }

    /// Which stage wins when two sources cover the same minute: a stage
    /// beats plain asleep, asleep beats awake, and anything beats in bed.
    var priority: Int {
        switch self {
        case .deep: 6
        case .rem: 5
        case .core: 4
        case .asleep: 3
        case .awake: 2
        case .inBed: 1
        }
    }

    /// Stages shown in the stage chart and totals, top to bottom.
    static let chartOrder: [SleepStage] = [.awake, .rem, .core, .deep]
}

/// The app or device that recorded a sample.
struct SleepSource: Hashable, Sendable {
    /// The source's bundle identifier.
    let id: String
    /// Recorded by an Apple Watch.
    let isWatch: Bool

    static let unknown = SleepSource(id: "", isWatch: false)
}

/// One recorded stretch of a stage, as read from Health.
struct SleepSample: Equatable, Sendable {
    let start: Date
    let end: Date
    let stage: SleepStage
    var source: SleepSource = .unknown
}

/// Sleep outside the main sleep of a night, such as an afternoon nap.
struct SleepNap: Identifiable, Equatable, Sendable {
    let segments: [SleepSegment]

    var id: Date { start }
    var start: Date { segments.first?.start ?? .distantPast }
    var end: Date { segments.last?.end ?? .distantPast }
    var asleep: TimeInterval {
        segments.filter(\.stage.isAsleep).reduce(0) { $0 + $1.duration }
    }
}

/// A run of one stage in a night, after overlaps are resolved.
struct SleepSegment: Identifiable, Equatable, Sendable {
    let start: Date
    let end: Date
    let stage: SleepStage

    var id: Date { start }
    var duration: TimeInterval { end.timeIntervalSince(start) }
}

/// One night of sleep, filed under the day it ends (the morning you wake).
struct SleepNight: Identifiable, Equatable, Sendable {
    /// Start of the day the night belongs to.
    let date: Date
    /// The main sleep: the longest stretch of sleep in the night.
    let segments: [SleepSegment]
    /// Other sleep filed under the same day, such as an afternoon nap.
    var naps: [SleepNap] = []

    var id: Date { date }

    /// Time asleep in the main sleep (any sleep stage). Naps are not included.
    var asleep: TimeInterval {
        segments.filter(\.stage.isAsleep).reduce(0) { $0 + $1.duration }
    }

    /// Time asleep including naps.
    var totalAsleep: TimeInterval {
        asleep + naps.reduce(0) { $0 + $1.asleep }
    }

    /// From getting into bed to getting up. Short stretches with no record
    /// (a Watch that lost contact) count as time in bed.
    var inBed: TimeInterval {
        guard let bedtime, let wakeTime else { return 0 }
        return wakeTime.timeIntervalSince(bedtime)
    }

    /// Deep and REM sleep together.
    var restorative: TimeInterval {
        duration(of: .deep) + duration(of: .rem)
    }

    var awake: TimeInterval { duration(of: .awake) }

    /// First moment of the night (getting into bed or falling asleep).
    var bedtime: Date? { segments.first?.start }

    /// Last moment of the night.
    var wakeTime: Date? { segments.last?.end }

    /// First time asleep.
    var sleepStart: Date? { segments.first(where: \.stage.isAsleep)?.start }

    /// Last time asleep.
    var sleepEnd: Date? { segments.last(where: \.stage.isAsleep)?.end }

    /// True when the night has REM, core or deep sleep.
    var hasStages: Bool {
        segments.contains { [.rem, .core, .deep].contains($0.stage) }
    }

    var hasSleep: Bool { asleep >= 60 }

    /// Asleep against time in bed, 0…1.
    var efficiency: Double? {
        guard inBed > 0, hasSleep else { return nil }
        return min(1, asleep / inBed)
    }

    func duration(of stage: SleepStage) -> TimeInterval {
        segments.filter { $0.stage == stage }.reduce(0) { $0 + $1.duration }
    }

    /// Shortest time awake that counts as waking up.
    static let minimumWakeUp: TimeInterval = 2 * 60

    /// Number of times awake for at least two minutes between falling
    /// asleep and waking for good. Awake, in bed and unrecorded time next
    /// to each other count as one wake-up.
    var wakeUps: Int {
        awakenings.count
    }

    /// Each time awake between falling asleep and waking for good, as
    /// start and end, two minutes or longer.
    var awakenings: [DateInterval] {
        guard let first = sleepStart, let last = sleepEnd else { return [] }
        var result: [DateInterval] = []
        var runStart: Date?
        var previousEnd = first
        for segment in segments where segment.end > first && segment.start < last {
            if segment.stage.isAsleep {
                let start = runStart ?? previousEnd
                if segment.start.timeIntervalSince(start) >= Self.minimumWakeUp {
                    result.append(DateInterval(start: start, end: segment.start))
                }
                runStart = nil
            } else if runStart == nil {
                runStart = min(segment.start, previousEnd)
            }
            previousEnd = segment.end
        }
        return result
    }
}

enum SleepNightBuilder {
    /// A night runs from 6 pm the day before to 6 pm on its day, so an
    /// afternoon nap counts with the night before it.
    static let dayBoundaryHour = 18

    /// The day a sample belongs to: the day its end falls on, moved to the
    /// next day after 6 pm.
    static func nightDate(forEnd end: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: end)
        let hour = calendar.component(.hour, from: end)
        guard hour >= dayBoundaryHour else { return day }
        return calendar.date(byAdding: .day, value: 1, to: day) ?? day
    }

    /// A break longer than this with no record splits the day into
    /// separate sleeps (the main sleep and naps).
    static let napGap: TimeInterval = 60 * 60

    /// Groups samples into nights. Each night's sleep comes from one source
    /// (see `primarySource`), so two apps recording the same night don't add
    /// up. The longest stretch of sleep is the main sleep; any other sleep
    /// that day is a nap.
    static func nights(from samples: [SleepSample], calendar: Calendar = .current) -> [Date: SleepNight] {
        let grouped = Dictionary(grouping: samples.filter { $0.end > $0.start }) {
            nightDate(forEnd: $0.end, calendar: calendar)
        }
        var result: [Date: SleepNight] = [:]
        for (date, daySamples) in grouped {
            if let night = night(on: date, from: daySamples) {
                result[date] = night
            }
        }
        return result
    }

    static func night(on date: Date, from samples: [SleepSample]) -> SleepNight? {
        let segments = resolve(singleSource(samples))
        let blocks = split(segments)
        guard !blocks.isEmpty else { return nil }
        let asleep = blocks.map { $0.filter(\.stage.isAsleep).reduce(0) { $0 + $1.duration } }
        guard let mainIndex = asleep.indices.max(by: { asleep[$0] < asleep[$1] }) else { return nil }
        let naps = blocks.indices
            .filter { $0 != mainIndex && asleep[$0] >= 60 }
            .map { SleepNap(segments: blocks[$0]) }
        return SleepNight(date: date, segments: blocks[mainIndex], naps: naps)
    }

    /// The source whose sleep is used for a night: an Apple Watch first,
    /// then a source with sleep stages, then the one with the most sleep.
    static func primarySource(_ samples: [SleepSample]) -> SleepSource? {
        let sleep = samples.filter { $0.stage != .inBed }
        let bySource = Dictionary(grouping: sleep, by: \.source)
        return bySource.max { a, b in
            rank(a.value, source: a.key) < rank(b.value, source: b.key)
        }?.key
    }

    private static func rank(_ samples: [SleepSample], source: SleepSource) -> (Int, Int, TimeInterval) {
        let staged = samples.contains { [.rem, .core, .deep].contains($0.stage) }
        let asleep = samples.filter(\.stage.isAsleep).reduce(0) { $0 + $1.end.timeIntervalSince($1.start) }
        return (source.isWatch ? 1 : 0, staged ? 1 : 0, asleep)
    }

    /// Sleep and awake records from the primary source, with in-bed
    /// records from every source.
    static func singleSource(_ samples: [SleepSample]) -> [SleepSample] {
        guard let primary = primarySource(samples) else { return samples }
        return samples.filter { $0.stage == .inBed || $0.source == primary }
    }

    /// Splits back-to-back segments wherever more than `napGap` has no
    /// record.
    static func split(_ segments: [SleepSegment]) -> [[SleepSegment]] {
        var blocks: [[SleepSegment]] = []
        for segment in segments {
            if let end = blocks.last?.last?.end, segment.start.timeIntervalSince(end) <= napGap {
                blocks[blocks.count - 1].append(segment)
            } else {
                blocks.append([segment])
            }
        }
        // In-bed time with no sleep next to it is not a separate sleep.
        return blocks.filter { block in block.contains { $0.stage != .inBed } }
    }

    /// Turns overlapping samples into back-to-back segments, one stage at
    /// a time, by splitting at every sample edge.
    static func resolve(_ samples: [SleepSample]) -> [SleepSegment] {
        // Plain "asleep" is dropped when another source has stages for the
        // same night, so the two don't double up.
        let staged = samples.contains { [.rem, .core, .deep].contains($0.stage) }
        let used = staged ? samples.filter { $0.stage != .asleep } : samples
        let edges = Set(used.flatMap { [$0.start, $0.end] }).sorted()
        guard edges.count > 1 else { return [] }

        var segments: [SleepSegment] = []
        for (start, end) in zip(edges, edges.dropFirst()) {
            let covering = used.filter { $0.start < end && $0.end > start }
            guard let stage = covering.map(\.stage).max(by: { $0.priority < $1.priority }) else { continue }
            if let last = segments.last, last.stage == stage, last.end == start {
                segments[segments.count - 1] = SleepSegment(start: last.start, end: end, stage: stage)
            } else {
                segments.append(SleepSegment(start: start, end: end, stage: stage))
            }
        }
        return segments
    }
}

/// Averages over the nights of a week or month that have sleep.
struct SleepPeriodSummary: Equatable {
    let nights: [SleepNight]

    init(nights: [SleepNight]) {
        self.nights = nights.filter(\.hasSleep).sorted { $0.date < $1.date }
    }

    var count: Int { nights.count }
    var isEmpty: Bool { nights.isEmpty }

    var averageAsleep: TimeInterval { average(\.asleep) }
    var averageInBed: TimeInterval { average(\.inBed) }
    var averageAwake: TimeInterval { average(\.awake) }

    var averageEfficiency: Double? {
        let values = nights.compactMap(\.efficiency)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Average time in each stage, over nights that have stages.
    func averageDuration(of stage: SleepStage) -> TimeInterval {
        let staged = stage == .asleep ? nights : nights.filter(\.hasStages)
        guard !staged.isEmpty else { return 0 }
        return staged.reduce(0) { $0 + $1.duration(of: stage) } / Double(staged.count)
    }

    var hasStages: Bool { nights.contains(where: \.hasStages) }

    /// Hours after noon the day before, so 11 pm is 11 and 7 am is 19.
    /// Averaging on this scale keeps midnight from splitting bedtimes.
    static func clockHours(_ date: Date, night: Date, calendar: Calendar = .current) -> Double {
        let noon = calendar.date(byAdding: .hour, value: -12, to: night) ?? night
        return date.timeIntervalSince(noon) / 3600
    }

    static func date(clockHours: Double, night: Date, calendar: Calendar = .current) -> Date {
        let noon = calendar.date(byAdding: .hour, value: -12, to: night) ?? night
        return noon.addingTimeInterval(clockHours * 3600)
    }

    var averageBedtimeHours: Double? {
        averageClock { $0.bedtime }
    }

    var averageWakeHours: Double? {
        averageClock { $0.wakeTime }
    }

    /// How much bedtime moves from night to night, in minutes (standard
    /// deviation). nil with fewer than two nights.
    var bedtimeSpreadMinutes: Double? {
        let values = nights.compactMap { night in
            night.bedtime.map { Self.clockHours($0, night: night.date) }
        }
        guard values.count > 1 else { return nil }
        let mean = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
        return variance.squareRoot() * 60
    }

    func nightsMeeting(goalHours: Double) -> Int {
        nights.filter { $0.asleep >= goalHours * 3600 - 60 }.count
    }

    private func average(_ value: (SleepNight) -> TimeInterval) -> TimeInterval {
        guard !nights.isEmpty else { return 0 }
        return nights.reduce(0) { $0 + value($1) } / Double(nights.count)
    }

    private func averageClock(_ time: (SleepNight) -> Date?) -> Double? {
        let values = nights.compactMap { night in
            time(night).map { Self.clockHours($0, night: night.date) }
        }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }
}

#if DEBUG
extension SleepNightBuilder {
    /// Made-up staged nights from `start` to today, for trying the Sleep
    /// tab in the Simulator. Some days also have an afternoon nap, and some
    /// nights a second app recording plain sleep over the same night.
    static func demoSamples(from start: Date, calendar: Calendar = .current) -> [SleepSample] {
        let watch = SleepSource(id: "com.apple.health.demo-watch", isWatch: true)
        let phoneApp = SleepSource(id: "com.example.demo-sleep-app", isWatch: false)
        var samples: [SleepSample] = []
        var day = calendar.startOfDay(for: start)
        let today = calendar.startOfDay(for: .now)
        let cycle: [(SleepStage, ClosedRange<Double>)] = [
            (.core, 15...30), (.deep, 20...45), (.core, 20...35), (.rem, 10...25), (.awake, 1...4)
        ]
        while day <= today {
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            // Seeded by the day, so a reload draws the same night.
            var generator = DemoRandom(seed: UInt64(day.timeIntervalSince1970))
            // Skip the odd night, as a forgotten Watch would.
            if Int.random(in: 0..<9, using: &generator) != 0 {
                let bedMinutes = Double.random(in: -95 ... 20, using: &generator)
                var time = day.addingTimeInterval(bedMinutes * 60)
                let inBedStart = time
                time.addTimeInterval(Double.random(in: 5...20, using: &generator) * 60)
                samples.append(SleepSample(start: inBedStart, end: time, stage: .awake, source: watch))
                let target = Double.random(in: 5.8...8.6, using: &generator) * 3600
                let sleepStart = time
                while time.timeIntervalSince(sleepStart) < target {
                    for (stage, minutes) in cycle {
                        let length = Double.random(in: minutes, using: &generator) * 60
                        let end = time.addingTimeInterval(length)
                        samples.append(SleepSample(start: time, end: end, stage: stage, source: watch))
                        time = end
                    }
                }
                samples.append(SleepSample(start: inBedStart, end: time, stage: .inBed, source: watch))
                // A second app that sees the whole night as asleep. The
                // Watch's stages should win.
                if Int.random(in: 0..<3, using: &generator) == 0 {
                    samples.append(SleepSample(start: inBedStart, end: time.addingTimeInterval(20 * 60), stage: .asleep, source: phoneApp))
                }
                // An afternoon nap now and then.
                if Int.random(in: 0..<4, using: &generator) == 0 {
                    let napStart = day.addingTimeInterval(Double.random(in: 13.5...15.5, using: &generator) * 3600)
                    let napEnd = napStart.addingTimeInterval(Double.random(in: 20...50, using: &generator) * 60)
                    samples.append(SleepSample(start: napStart, end: napEnd, stage: .core, source: watch))
                }
                samples.removeAll { $0.start > .now }
                samples = samples.map { sample in
                    sample.end > .now
                        ? SleepSample(start: sample.start, end: .now, stage: sample.stage, source: sample.source)
                        : sample
                }
            }
            day = next
        }
        return samples
    }
}

/// A small seeded generator (SplitMix64) for repeatable demo nights.
struct DemoRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
#endif
