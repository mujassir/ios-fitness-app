import Foundation

/// How someone was moving in a stretch of a race.
enum RaceMovement: String, CaseIterable, Identifiable, Sendable {
    case run
    case jog
    case walk
    case stopped

    var id: String { rawValue }

    init(_ kind: ActivityKind) {
        switch kind {
        case .run: self = .run
        case .jog: self = .jog
        case .walk: self = .walk
        }
    }
}

/// A race that's been run (or walked). Only what the person entered is kept;
/// the result is read from Health each time, so there's no copy of it here.
struct PastRace: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var name = ""
    /// The race day (any time on it).
    var date: Date
    var distance: RaceGoal.Distance
    /// The distance in metres when `distance` is `.custom`.
    var customMeters: Double?
    var goalSeconds: TimeInterval?
    /// The organiser's time, when the person typed it in. It wins over the
    /// time worked out from Health.
    var officialSeconds: TimeInterval?

    var meters: Double { distance.meters ?? customMeters ?? 0 }

    func title(metric: Bool) -> String {
        RaceGoal(name: name, date: date, distance: distance, customMeters: customMeters).title(metric: metric)
    }

    /// True for the same distance on the same local day.
    func matches(_ race: RaceGoal, calendar: Calendar = .current) -> Bool {
        abs(race.meters - meters) < 1 && calendar.isDate(race.date, inSameDayAs: date)
    }
}

extension PastRace {
    init(_ race: RaceGoal) {
        self.init(
            // An organised race is saved by its event, with no name of its own.
            name: race.event.map { String(localized: $0.name) } ?? race.name,
            date: race.date,
            distance: race.distance,
            customMeters: race.customMeters,
            goalSeconds: race.goalSeconds
        )
    }
}

/// The start and end of a workout recorded on race day.
struct RaceWindow: Equatable, Sendable {
    let start: Date
    let end: Date
}

/// A race from its first step to its last, whatever the speed: running,
/// jogging, walking and standing still all count. Sessions can't be used for
/// this, since a long walk or stop splits them.
struct RaceResult: Equatable, Sendable {
    /// Up to a minute of the race at one speed. Pieces follow each other
    /// without gaps; a minute with no movement is a `.stopped` piece.
    struct Piece: Equatable, Sendable {
        var start: Date
        var duration: TimeInterval
        var meters: Double
        var steps: Double
        var calories: Double
        var movement: RaceMovement
    }

    struct Part: Identifiable, Equatable, Sendable {
        let movement: RaceMovement
        var duration: TimeInterval = 0
        var meters: Double = 0
        var steps: Double = 0

        var id: RaceMovement { movement }
    }

    struct Segment: Identifiable, Equatable, Sendable {
        let id: Int
        let movement: RaceMovement
        var duration: TimeInterval
    }

    struct Split: Identifiable, Equatable, Sendable {
        let id: Int
        /// Distance from the start to the end of this split.
        let endMeters: Double
        let meters: Double
        let duration: TimeInterval

        var secondsPerMeter: Double { meters > 0 ? duration / meters : 0 }
    }

    /// The race's own distance. Piece distances are scaled to add up to it,
    /// so splits line up with the course markers.
    let meters: Double
    /// What Health measured, before scaling.
    let measuredMeters: Double
    let pieces: [Piece]

    var start: Date { pieces.first?.start ?? .distantPast }
    /// Start to finish, with every stop: how races are timed.
    var elapsed: TimeInterval { pieces.reduce(0) { $0 + $1.duration } }
    var steps: Int { Int(pieces.reduce(0) { $0 + $1.steps }.rounded()) }
    var calories: Double { pieces.reduce(0) { $0 + $1.calories } }

    /// Time, distance and steps for each way of moving, in a fixed order.
    var parts: [Part] {
        RaceMovement.allCases.map(part)
    }

    func part(_ movement: RaceMovement) -> Part {
        pieces.reduce(into: Part(movement: movement)) { part, piece in
            guard piece.movement == movement else { return }
            part.duration += piece.duration
            part.meters += piece.meters
            part.steps += piece.steps
        }
    }

    /// Neighbouring pieces with the same movement joined, for the timeline.
    var segments: [Segment] {
        pieces.reduce(into: []) { segments, piece in
            if segments.last?.movement == piece.movement {
                segments[segments.count - 1].duration += piece.duration
            } else {
                segments.append(Segment(id: segments.count, movement: piece.movement, duration: piece.duration))
            }
        }
    }

    /// Seconds from the start until `target` metres were covered.
    func time(at target: Double) -> TimeInterval {
        var covered = 0.0
        var time = 0.0
        for piece in pieces {
            if piece.meters > 0, covered + piece.meters >= target {
                return time + piece.duration * max(0, target - covered) / piece.meters
            }
            covered += piece.meters
            time += piece.duration
        }
        return time
    }

    /// Times for each `unitMeters`, with a shorter last one when the
    /// distance isn't a whole number of them.
    func splits(unitMeters: Double) -> [Split] {
        guard unitMeters > 0, meters > 0 else { return [] }
        var splits: [Split] = []
        var from = 0.0
        // Under 2% of a split left over is joined to the last one.
        while meters - from > unitMeters * 0.02 {
            var to = from + unitMeters
            if meters - to <= unitMeters * 0.02 { to = meters }
            splits.append(Split(
                id: splits.count + 1,
                endMeters: to,
                meters: to - from,
                duration: time(at: to) - time(at: from)
            ))
            from = to
        }
        return splits
    }

    var firstHalf: TimeInterval { time(at: meters / 2) }
    var secondHalf: TimeInterval { elapsed - firstHalf }
}

/// Finds a race in a day of one-minute Health data.
enum RaceFinder {
    /// The distance Health measured may be this much of the race's: a GPS
    /// watch often reads a little long, a phone a little short.
    static let tolerance = 0.95...1.10
    /// Without a workout, a pause longer than this ends the outing.
    static let maxPause: TimeInterval = 15 * 60
    /// Slower than this is standing around, not walking.
    static let minMovingSpeedKmh = 1.0

    /// The race of `meters` that started on the day of `date`, or nil when
    /// nothing in `bins` is long enough.
    ///
    /// A recorded workout close to the distance is used from start to end.
    /// Without one, it's the fastest stretch of the race distance within one
    /// outing, which leaves out the walk to the start and home again.
    static func find(
        meters: Double,
        on date: Date,
        bins: [ActivityBin],
        workouts: [RaceWindow],
        detection: ActivityDetectionSettings,
        calendar: Calendar = .current
    ) -> RaceResult? {
        guard meters > 0 else { return nil }
        let bins = bins.sorted { $0.start < $1.start }
        let onDay = { (start: Date) in calendar.isDate(start, inSameDayAs: date) }

        let recorded = workouts
            .filter { onDay($0.start) && $0.end > $0.start }
            .map { ($0, distance(in: $0, bins: bins, detection: detection)) }
            .filter { tolerance.contains($0.1 / meters) }
            .min { abs($0.1 - meters) < abs($1.1 - meters) }
        if let (window, measured) = recorded, isPlausible(measured, window.end.timeIntervalSince(window.start)) {
            return result(meters: meters, window: window, bins: bins, detection: detection)
        }

        let outings = outings(bins).filter { onDay($0[0].start) }
        let fastest = outings
            .compactMap { fastestWindow(meters: meters, in: $0, detection: detection) }
            .min { $0.end.timeIntervalSince($0.start) < $1.end.timeIntervalSince($1.start) }
        if let fastest {
            return result(meters: meters, window: fastest, bins: bins, detection: detection)
        }

        // Nothing reached the full distance: an outing that only just falls
        // short is the race, measured a little low.
        let nearly = outings
            .map { RaceWindow(start: $0[0].start, end: $0[$0.count - 1].end) }
            .map { ($0, distance(in: $0, bins: bins, detection: detection)) }
            .filter { tolerance.contains($0.1 / meters) && isPlausible($0.1, $0.0.end.timeIntervalSince($0.0.start)) }
            .max { $0.1 < $1.1 }
        return nearly.flatMap { result(meters: meters, window: $0.0, bins: bins, detection: detection) }
    }

    private static func isPlausible(_ meters: Double, _ seconds: TimeInterval) -> Bool {
        seconds > 0 && meters / seconds <= PersonalBests.maxPlausibleSpeed
    }

    /// Bins with no pause longer than `maxPause` between them.
    private static func outings(_ bins: [ActivityBin]) -> [[ActivityBin]] {
        bins.reduce(into: []) { outings, bin in
            if let last = outings.last?.last, bin.start.timeIntervalSince(last.end) <= maxPause {
                outings[outings.count - 1].append(bin)
            } else {
                outings.append([bin])
            }
        }
    }

    /// The shortest time to cover `meters` in `bins`, stops included.
    private static func fastestWindow(
        meters: Double,
        in bins: [ActivityBin],
        detection: ActivityDetectionSettings
    ) -> RaceWindow? {
        let distances = bins.map { distance(of: $0, detection: detection) }
        var best: RaceWindow?
        var covered = 0.0
        var end = 0
        for start in bins.indices {
            while end < bins.count, covered < meters {
                covered += distances[end]
                end += 1
            }
            guard covered >= meters else { break }
            // The finish falls inside the last minute added.
            let last = bins[end - 1]
            let spare = distances[end - 1] > 0 ? (covered - meters) / distances[end - 1] : 0
            let window = RaceWindow(start: bins[start].start, end: last.end.addingTimeInterval(-spare * ActivityBin.length))
            let duration = window.end.timeIntervalSince(window.start)
            if isPlausible(meters, duration), best.map({ duration < $0.end.timeIntervalSince($0.start) }) ?? true {
                best = window
            }
            covered -= distances[start]
        }
        return best
    }

    private static func distance(of bin: ActivityBin, detection: ActivityDetectionSettings) -> Double {
        if bin.distanceMeters > 1 { return bin.distanceMeters }
        if let speed = bin.speedMetersPerSecond, speed > 0.4 { return speed * ActivityBin.length }
        return bin.steps * detection.walkStrideMeters
    }

    /// The part of `bin`'s minute inside `window`, 0 to 1.
    private static func overlap(_ bin: ActivityBin, _ window: RaceWindow) -> Double {
        let seconds = min(bin.end, window.end).timeIntervalSince(max(bin.start, window.start))
        return max(0, seconds) / ActivityBin.length
    }

    private static func distance(in window: RaceWindow, bins: [ActivityBin], detection: ActivityDetectionSettings) -> Double {
        bins.reduce(0) { $0 + distance(of: $1, detection: detection) * overlap($1, window) }
    }

    private static func result(
        meters: Double,
        window: RaceWindow,
        bins: [ActivityBin],
        detection: ActivityDetectionSettings
    ) -> RaceResult? {
        let measured = distance(in: window, bins: bins, detection: detection)
        guard measured > 0 else { return nil }
        let scale = meters / measured
        var pieces: [RaceResult.Piece] = []
        var cursor = window.start

        func addStop(until end: Date) {
            let gap = end.timeIntervalSince(cursor)
            guard gap > 0 else { return }
            pieces.append(.init(start: cursor, duration: gap, meters: 0, steps: 0, calories: 0, movement: .stopped))
            cursor = end
        }

        for bin in bins {
            let share = overlap(bin, window)
            guard share > 0 else { continue }
            addStop(until: max(bin.start, window.start))
            let speed = bin.speedKmh
            pieces.append(.init(
                start: cursor,
                duration: share * ActivityBin.length,
                meters: distance(of: bin, detection: detection) * share * scale,
                steps: bin.steps * share,
                calories: bin.calories * share,
                movement: speed < minMovingSpeedKmh ? .stopped : RaceMovement(detection.kind(fromSpeedKmh: speed))
            ))
            cursor = min(bin.end, window.end)
        }
        addStop(until: window.end)
        return RaceResult(meters: meters, measuredMeters: measured, pieces: pieces)
    }
}

/// Runs already in Health that look like a half or full marathon and aren't
/// in the race list, offered as races to add. Shorter races are left out:
/// 5 and 10 km are everyday training distances.
enum RaceSuggestions {
    struct Suggestion: Identifiable, Equatable, Sendable {
        let start: Date
        let distance: RaceGoal.Distance

        var id: Date { start }
    }

    static let shown = 3
    /// How far over the race distance a run may be and still look like it.
    static let ratio = 0.99...1.04

    static func find(sessions: [HealthActivitySession]) -> [Suggestion] {
        sessions
            .compactMap { session -> Suggestion? in
                let match = [RaceGoal.Distance.half, .marathon].first {
                    ratio.contains(session.distanceMeters / ($0.meters ?? 1))
                }
                return match.map { Suggestion(start: session.start, distance: $0) }
            }
            .sorted { $0.start > $1.start }
    }

    /// The newest few that aren't already a race or turned down.
    static func open(
        _ all: [Suggestion],
        races: [PastRace],
        dismissed: Set<Date>,
        calendar: Calendar = .current
    ) -> [Suggestion] {
        Array(all.filter { item in
            !dismissed.contains(item.start)
                && !races.contains { calendar.isDate($0.date, inSameDayAs: item.start) }
        }.prefix(shown))
    }
}
