import Foundation

/// What a comparison chart adds up.
enum ComparisonMetric: Hashable {
    case steps
    case energy
    case distance(ActivityKind)
}

/// How the period being viewed compares with the usual amount.
enum ComparisonVerdict: Equatable {
    case below
    case near
    case above

    /// Within this share of the average counts as "near" (10%).
    static let tolerance = 0.1

    var message: String {
        switch self {
        case .below: String(localized: "You are doing less than usual.")
        case .near: String(localized: "You are doing fine.")
        case .above: String(localized: "Congrats, you are doing better than usual.")
        }
    }

    static func between(current: Double, average: Double, tolerance: Double = tolerance) -> ComparisonVerdict {
        // Nothing usual to compare against: any activity is better than usual.
        guard average > 0.0001 else { return current > 0.0001 ? .above : .near }
        let ratio = current / average
        if ratio < 1 - tolerance { return .below }
        if ratio > 1 + tolerance { return .above }
        return .near
    }
}

/// A running total for one day or week, against the average running total
/// of the days or weeks before it, like Health's "by this point" cards.
///
/// Daily compares the day with the 7 days before it, in 15-minute steps.
/// Week compares the week with the 4 weeks before it, in 1-hour steps.
struct PeriodComparison: Equatable {
    enum Scope: Hashable {
        case day
        case week

        var slotLength: TimeInterval {
            switch self {
            case .day: 15 * 60
            case .week: 60 * 60
            }
        }

        /// How many earlier days or weeks make up the average.
        var previousCount: Int {
            switch self {
            case .day: 7
            case .week: 4
            }
        }

        var averageCaption: String {
            switch self {
            case .day: String(localized: "Average is the 7 days before.")
            case .week: String(localized: "Average is the 4 weeks before.")
            }
        }
    }

    let scope: Scope
    let start: Date
    let end: Date
    /// Running total at the end of each slot, up to now for the current period.
    let current: [Double]
    /// Average running total of the earlier periods, for every slot.
    let average: [Double]
    /// Where now falls, in slots from the start. Nil for a finished period.
    let nowPosition: Double?

    var slotLength: TimeInterval { scope.slotLength }
    var slotCount: Int { average.count }

    /// The period's total so far.
    var currentValue: Double { current.last ?? 0 }

    /// The usual total by the same point (now, or the end of the period).
    var averageValue: Double {
        guard let nowPosition else { return average.last ?? 0 }
        return Self.value(of: average, at: nowPosition)
    }

    var verdict: ComparisonVerdict {
        .between(current: currentValue, average: averageValue)
    }

    /// Reads a running total between slot ends, treating it as 0 at the start.
    static func value(of cumulative: [Double], at position: Double) -> Double {
        guard !cumulative.isEmpty else { return 0 }
        let clamped = min(max(position, 0), Double(cumulative.count))
        let lower = Int(clamped.rounded(.down))
        let fraction = clamped - Double(lower)
        let lowerValue = lower == 0 ? 0 : cumulative[lower - 1]
        guard fraction > 0, lower < cumulative.count else { return lowerValue }
        return lowerValue + (cumulative[lower] - lowerValue) * fraction
    }

    /// Builds the comparison from per-slot amounts.
    /// - Parameters:
    ///   - currentSlots: amounts for the period being viewed.
    ///   - previousSlots: amounts for each earlier period, same slot count.
    static func make(
        scope: Scope,
        start: Date,
        end: Date,
        currentSlots: [Double],
        previousSlots: [[Double]],
        now: Date = .now
    ) -> PeriodComparison {
        let count = currentSlots.count
        let nowPosition: Double? = (now >= start && now < end)
            ? now.timeIntervalSince(start) / scope.slotLength
            : nil
        var running = cumulative(currentSlots)
        if let nowPosition {
            // Keep the slot that holds now; later slots are still to come.
            running = Array(running.prefix(min(count, Int(nowPosition.rounded(.down)) + 1)))
        }
        let averageSlots: [Double] = (0..<count).map { index in
            guard !previousSlots.isEmpty else { return 0 }
            let total = previousSlots.reduce(0.0) { $0 + ($1.indices.contains(index) ? $1[index] : 0) }
            return total / Double(previousSlots.count)
        }
        return PeriodComparison(
            scope: scope,
            start: start,
            end: end,
            current: running,
            average: cumulative(averageSlots),
            nowPosition: nowPosition
        )
    }

    static func cumulative(_ amounts: [Double]) -> [Double] {
        var total = 0.0
        return amounts.map { total += $0; return total }
    }

    /// Spreads each amount over the slots its time span overlaps, in
    /// proportion to the overlap. An instant (no length) lands in its slot.
    static func slotTotals(
        start: Date,
        slotLength: TimeInterval,
        count: Int,
        spans: [(start: Date, end: Date, amount: Double)]
    ) -> [Double] {
        guard count > 0 else { return [] }
        var slots = [Double](repeating: 0, count: count)
        let periodEnd = start.addingTimeInterval(slotLength * Double(count))
        for span in spans where span.amount != 0 {
            let length = span.end.timeIntervalSince(span.start)
            if length <= 0 {
                guard span.start >= start, span.start < periodEnd else { continue }
                let index = Int(span.start.timeIntervalSince(start) / slotLength)
                slots[min(index, count - 1)] += span.amount
                continue
            }
            let from = max(span.start, start)
            let to = min(span.end, periodEnd)
            guard from < to else { continue }
            var index = Int(from.timeIntervalSince(start) / slotLength)
            while index < count {
                let slotStart = start.addingTimeInterval(Double(index) * slotLength)
                let slotEnd = slotStart.addingTimeInterval(slotLength)
                if slotStart >= to { break }
                let overlap = min(slotEnd, to).timeIntervalSince(max(slotStart, from))
                if overlap > 0 { slots[index] += span.amount * overlap / length }
                index += 1
            }
        }
        return slots
    }
}
