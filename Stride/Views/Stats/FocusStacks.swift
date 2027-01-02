import SwiftUI
import Charts

/// Running, Jogging or Walk tab: distance against the goal, that kind's
/// totals, and its sessions.
struct KindFocusStack: View {
    @Environment(AppModel.self) private var model
    let kind: ActivityKind
    let breakdown: ActivityStatsBreakdown
    let caption: String
    let goalPeriod: GoalPeriod
    /// Days in the period up to today; the by-day list shows when more than one.
    var days: [Date] = []
    var selectedDay: Date = .now
    var isCurrentPeriod: Bool = true
    var celebrationPeriodAnchor: Date = GoalPeriod.celebrationAnchor(.daily)
    @State private var celebrationRingCenter: CGPoint?

    private var stats: ActivityKindStats {
        breakdown.byKind[kind] ?? ActivityKindStats()
    }

    private var sessions: [HealthActivitySession] {
        breakdown.sessions.filter { $0.kind == kind }.sorted { $0.start > $1.start }
    }

    private var metric: Bool { model.settings.usesMetric }

    private var goalMeters: Double? {
        model.settings.distanceGoalKm(for: kind, goalPeriod).map { $0 * 1000 }
    }

    private var goalCaption: String {
        guard let goalMeters else { return String(localized: "No \(kind.title.lowercased()) goal set") }
        return String(localized: "of \(Formatters.distance(goalMeters, metric: metric)) \(kind.title.lowercased()) goal")
    }

    var body: some View {
        VStack(spacing: 20) {
            CaptionShareRow(
                caption: caption,
                content: breakdown.isEmpty ? nil : ShareCards.kind(kind, caption: caption, breakdown: breakdown, settings: model.settings)
            )

            HealthAccessBanner(isEmpty: breakdown.isEmpty)

            if kind == .run, goalPeriod == .daily, isCurrentPeriod {
                RaceCountdownCard()
            }

            GoalRingView(
                progress: goalMeters.map { $0 > 0 ? stats.distanceMeters / $0 : 0 } ?? 0,
                value: Formatters.distance(stats.distanceMeters, metric: metric),
                caption: goalCaption,
                color: kind.color
            )
            .captureCelebrationRingCenter()
            .frame(maxWidth: 280)
            .frame(maxWidth: .infinity)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Time"),
                    value: Formatters.duration(stats.duration),
                    unit: "",
                    symbol: "clock.fill"
                )
                MetricTile(
                    title: String(localized: "Pace"),
                    value: Formatters.pace(secondsPerMeter: stats.averagePaceSecondsPerMeter, metric: metric),
                    unit: "",
                    symbol: "speedometer"
                )
                MetricTile(
                    title: String(localized: "Energy"),
                    value: Formatters.calories(stats.calories),
                    unit: Formatters.energyUnit,
                    symbol: "flame.fill"
                )
                MetricTile(
                    title: String(localized: "Steps"),
                    value: Formatters.steps(stats.steps),
                    unit: String(localized: "steps"),
                    symbol: "shoeprints.fill"
                )
            }

            if kind == .run, goalPeriod == .weekly, !model.trainingWeeks.isEmpty {
                TrainingWeeksChart(
                    weeks: model.trainingWeeks,
                    goalMeters: model.settings.distanceGoalKm(for: .run, .weekly).map { $0 * 1000 },
                    metric: metric
                )
            }

            if days.count > 1 {
                dayList
            }

            if !sessions.isEmpty {
                sessionList
            }

            if let comparison = ComparisonSource.comparison(
                .distance(kind),
                goalPeriod: goalPeriod,
                selectedDay: selectedDay,
                days: days,
                model: model
            ) {
                PeriodComparisonCard(comparison: comparison, tint: kind.color) { meters in
                    (Formatters.distanceValue(meters, metric: metric), Formatters.distanceUnit(meters, metric: metric))
                }
            }
        }
        .coordinateSpace(name: "celebration-ring-space")
        .onPreferenceChange(CelebrationRingCenterPreferenceKey.self) { celebrationRingCenter = $0 }
        .celebrateGoals(
            tabs: [activityTab],
            breakdown: breakdown,
            goalPeriod: goalPeriod,
            periodAnchor: celebrationPeriodAnchor,
            isCurrentPeriod: isCurrentPeriod,
            burstOrigin: celebrationRingCenter
        )
    }

    private var activityTab: ActivityTab {
        switch kind {
        case .run: .run
        case .jog: .jog
        case .walk: .walk
        }
    }

    /// Distance of this kind on each day, against the daily goal.
    private var dayList: some View {
        let dailyGoal = model.settings.distanceGoalKm(for: kind, .daily).map { $0 * 1000 }
        let rows = days.sorted(by: >).map { day in
            let stats = model.health.stats(
                on: day,
                detection: model.settings.detection,
                weightKilograms: model.settings.weightKilograms
            )
            return (day, (stats.byKind[kind] ?? ActivityKindStats()).distanceMeters)
        }
        let maxValue = max(dailyGoal ?? 0, rows.map(\.1).max() ?? 0)
        return VStack(alignment: .leading, spacing: 12) {
            Text("By each day")
                .font(.headline)

            ForEach(rows, id: \.0) { day, meters in
                HStack(spacing: 12) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated).day()))
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 64, alignment: .leading)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(kind.color.opacity(meters >= (dailyGoal ?? 0) ? 1 : 0.45))
                            .frame(width: max(4, proxy.size.width * meters / max(maxValue, 1)))
                    }
                    .frame(height: 10)
                    Text(Formatters.distance(meters, metric: metric))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(width: 76, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).month().day())): \(Formatters.distance(meters, metric: metric))")
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var sessionList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Sessions")
                    .font(.headline)
                Spacer()
                Text("\(sessions.count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if sessions.isEmpty {
                Text(emptyText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(sessions) { session in
                    NavigationLink {
                        SessionDetailView(session: session, metric: metric)
                    } label: {
                        HealthSessionRow(session: session, metric: metric)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var emptyText: String {
        switch kind {
        case .walk:
            String(localized: "No steady walks in this period. Moving around at home or in the office isn't listed as a session.")
        case .jog:
            String(localized: "No jogs in this period.")
        case .run:
            String(localized: "No runs in this period.")
        }
    }
}

/// Steps tab: steps against the step goal, plus steps for each day.
struct StepsFocusStack: View {
    @Environment(AppModel.self) private var model
    let breakdown: ActivityStatsBreakdown
    let caption: String
    let days: [Date]
    let goalPeriod: GoalPeriod
    var selectedDay: Date = .now
    var isCurrentPeriod: Bool = true
    var celebrationPeriodAnchor: Date = GoalPeriod.celebrationAnchor(.daily)
    @State private var celebrationRingCenter: CGPoint?

    private var metric: Bool { model.settings.usesMetric }

    private var goal: Int { model.settings.stepGoal(goalPeriod) }

    var body: some View {
        let totals = breakdown.totals
        VStack(spacing: 20) {
            CaptionShareRow(
                caption: caption,
                content: breakdown.isEmpty ? nil : ShareCards.steps(caption: caption, breakdown: breakdown, days: days, daySummary: model.health.metrics(on:), settings: model.settings)
            )

            HealthAccessBanner(isEmpty: breakdown.isEmpty)

            GoalRingView(
                progress: goal > 0 ? Double(totals.steps) / Double(goal) : 0,
                value: Formatters.steps(totals.steps),
                caption: String(localized: "of \(Formatters.steps(goal)) steps"),
                color: Palette.steps
            )
            .captureCelebrationRingCenter()
            .frame(maxWidth: 280)
            .frame(maxWidth: .infinity)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Distance"),
                    value: Formatters.distanceValue(totals.distanceMeters, metric: metric),
                    unit: Formatters.distanceUnit(totals.distanceMeters, metric: metric),
                    symbol: "point.bottomleft.forward.to.point.topright.scurvepath"
                )
                MetricTile(
                    title: String(localized: "Energy"),
                    value: Formatters.calories(totals.calories),
                    unit: Formatters.energyUnit,
                    symbol: "flame.fill"
                )
            }

            if days.count > 1 {
                dayList
            }

            if let comparison = ComparisonSource.comparison(
                .steps,
                goalPeriod: goalPeriod,
                selectedDay: selectedDay,
                days: days,
                model: model
            ) {
                PeriodComparisonCard(comparison: comparison, tint: Palette.steps) { steps in
                    (Formatters.steps(Int(steps.rounded())), String(localized: "steps"))
                }
            }
        }
        .coordinateSpace(name: "celebration-ring-space")
        .onPreferenceChange(CelebrationRingCenterPreferenceKey.self) { celebrationRingCenter = $0 }
        .celebrateGoals(
            tabs: [.stepper],
            breakdown: breakdown,
            goalPeriod: goalPeriod,
            periodAnchor: celebrationPeriodAnchor,
            isCurrentPeriod: isCurrentPeriod,
            burstOrigin: celebrationRingCenter
        )
    }

    private var dayList: some View {
        let goal = model.settings.dailyStepGoal
        let rows = days.sorted(by: >).map { ($0, model.health.metrics(on: $0).steps) }
        let maxSteps = max(goal, rows.map(\.1).max() ?? 0)
        return VStack(alignment: .leading, spacing: 12) {
            Text("By each day")
                .font(.headline)

            ForEach(rows, id: \.0) { day, steps in
                HStack(spacing: 12) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated).day()))
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 64, alignment: .leading)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(Palette.steps.opacity(steps >= goal ? 1 : 0.45))
                            .frame(width: max(4, proxy.size.width * Double(steps) / Double(max(maxSteps, 1))))
                    }
                    .frame(height: 10)
                    Text(Formatters.steps(steps))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(width: 64, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).month().day())): \(steps) steps")
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct GoalRingView: View {
    let progress: Double
    let value: String
    let caption: String
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .stroke(Palette.ringTrack, lineWidth: 18)

            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(
                    AngularGradient(colors: [color.opacity(0.4), color], center: .center),
                    style: StrokeStyle(lineWidth: 18, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.6), value: progress)

            VStack(spacing: 6) {
                Text(value)
                    .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(caption)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value), \(caption)")
    }
}

/// Summary tab: one ring per enabled tab (Running, Jogging, Walk, Steps, Energy),
/// outermost first, each filled against that tab's goal for the period.
struct SummaryRings: View {
    @Environment(AppModel.self) private var model
    let breakdown: ActivityStatsBreakdown
    let goalPeriod: GoalPeriod

    struct Ring: Identifiable {
        let id: ActivityTab
        let title: String
        let symbol: String
        let color: Color
        let progress: Double
        /// Amount against the goal, e.g. "6,420 of 10,000".
        let detail: String
        /// Amount alone, e.g. "6,420" (Week and Month list this).
        let value: String
        /// False when there's nothing yet, so the ring is left out.
        let hasValue: Bool
    }

    static let stepsColor = Palette.steps
    static let energyColor = Palette.energy

    private var metric: Bool { model.settings.usesMetric }

    private var rings: [Ring] {
        return Self.shownTabs(model.settings)
            .map { Self.ring(for: $0, settings: model.settings, breakdown: breakdown, goalPeriod: goalPeriod) }
            .filter(\.hasValue)
    }

    /// The modes shown as rings: the tabs that are on, or Steps when none are.
    static func shownTabs(_ settings: AppSettings) -> [ActivityTab] {
        // Sleep and Race have their own tab but no ring; with no activity
        // tab on, the ring still shows steps.
        let enabled = settings.orderedEnabledTabs.filter(\.isActivity)
        return enabled.isEmpty ? [ActivityTab.stepper] : enabled
    }

    /// One ring per mode for `breakdown`, filled against `goalPeriod`'s goal.
    static func ring(
        for tab: ActivityTab,
        settings: AppSettings,
        breakdown: ActivityStatsBreakdown,
        goalPeriod: GoalPeriod
    ) -> Ring {
        let metric = settings.usesMetric
        switch tab.focus {
        case .kind(let kind):
            let meters = (breakdown.byKind[kind] ?? ActivityKindStats()).distanceMeters
            let goal = settings.distanceGoalKm(for: kind, goalPeriod).map { $0 * 1000 }
            let distance = Formatters.distance(meters, metric: metric)
            return Ring(
                id: tab,
                title: tab.title,
                symbol: tab.symbol,
                color: kind.color,
                progress: goal.map { $0 > 0 ? meters / $0 : 0 } ?? 0,
                detail: goal.map { String(localized: "\(distance) of \(Formatters.distance($0, metric: metric))") } ?? distance,
                value: Formatters.distance(meters, metric: metric),
                hasValue: meters >= 1
            )
        case .energy:
            let kcal = breakdown.totals.calories
            let goal = settings.energyGoal(goalPeriod)
            return Ring(
                id: tab,
                title: tab.title,
                symbol: tab.symbol,
                color: Self.energyColor,
                progress: goal > 0 ? kcal / Double(goal) : 0,
                detail: String(localized: "\(Formatters.calories(kcal)) of \(Formatters.steps(goal)) kcal"),
                value: String(localized: "\(Formatters.calories(kcal)) kcal"),
                hasValue: kcal >= 0.5
            )
        case .sleep, .race:
            // Sleep and Race aren't rings; `shownTabs` leaves them out.
            return Ring(
                id: tab,
                title: tab.title,
                symbol: tab.symbol,
                color: tab.color,
                progress: 0,
                detail: "",
                value: "",
                hasValue: false
            )
        case .steps, .summary:
            let steps = breakdown.totals.steps
            let goal = settings.stepGoal(goalPeriod)
            return Ring(
                id: tab,
                title: String(localized: "Steps"),
                symbol: tab.symbol,
                color: Self.stepsColor,
                progress: goal > 0 ? Double(steps) / Double(goal) : 0,
                detail: String(localized: "\(Formatters.steps(steps)) of \(Formatters.steps(goal))"),
                value: Formatters.steps(steps),
                hasValue: steps > 0
            )
        }
    }

    var body: some View {
        let rings = rings
        if rings.isEmpty {
            HStack(spacing: 16) {
                Circle()
                    .stroke(Palette.ringTrack, lineWidth: 14)
                    .frame(width: 56, height: 56)
                Text(emptyText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        } else {
            ringCard(rings)
        }
    }

    private var emptyText: String {
        switch goalPeriod {
        case .daily: String(localized: "No activity yet for this day.")
        case .weekly: String(localized: "No activity yet for this week.")
        case .monthly: String(localized: "No activity yet this month.")
        }
    }

    private func ringCard(_ rings: [Ring]) -> some View {
        HStack(spacing: 20) {
            ConcentricRings(rings: rings)
                .frame(width: 168, height: 168)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(rings) { ring in
                    HStack(spacing: 10) {
                        Image(systemName: ring.symbol)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ring.color)
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ring.title)
                                .font(.subheadline.weight(.semibold))
                            // Daily shows progress to the goal; Week and Month
                            // just the amount.
                            Text(goalPeriod == .daily ? ring.detail : ring.value)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(ring.title): \(ring.detail), \(Int(min(ring.progress, 9.99) * 100)) percent")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct ConcentricRings: View {
    let rings: [SummaryRings.Ring]

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let count = CGFloat(max(rings.count, 1))
            // Thinner rings when there are more of them.
            let gap: CGFloat = 4
            let line = min(20, (size / 2 - gap * (count - 1)) / count * 0.9)
            ZStack {
                ForEach(Array(rings.enumerated()), id: \.element.id) { index, ring in
                    let inset = CGFloat(index) * (line + gap) + line / 2
                    let progress = min(max(ring.progress, 0), 1)
                    ZStack {
                        Circle()
                            .stroke(ring.color.opacity(0.18), lineWidth: line)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(ring.color, style: StrokeStyle(lineWidth: line, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.easeInOut(duration: 0.6), value: progress)
                    }
                    .padding(inset)
                }
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

/// Energy tab: active energy against the energy goal, plus energy for each day.
struct EnergyFocusStack: View {
    @Environment(AppModel.self) private var model
    let breakdown: ActivityStatsBreakdown
    let caption: String
    let days: [Date]
    let goalPeriod: GoalPeriod
    var selectedDay: Date = .now
    var isCurrentPeriod: Bool = true
    var celebrationPeriodAnchor: Date = GoalPeriod.celebrationAnchor(.daily)
    @State private var celebrationRingCenter: CGPoint?

    private var metric: Bool { model.settings.usesMetric }

    private var goal: Int { model.settings.energyGoal(goalPeriod) }

    var body: some View {
        let totals = breakdown.totals
        VStack(spacing: 20) {
            CaptionShareRow(
                caption: caption,
                content: breakdown.isEmpty ? nil : ShareCards.energy(caption: caption, breakdown: breakdown, days: days, daySummary: model.health.metrics(on:))
            )

            HealthAccessBanner(isEmpty: breakdown.isEmpty)

            GoalRingView(
                progress: goal > 0 ? totals.calories / Double(goal) : 0,
                value: Formatters.calories(totals.calories),
                caption: String(localized: "of \(Formatters.steps(goal)) kcal"),
                color: SummaryRings.energyColor
            )
            .captureCelebrationRingCenter()
            .frame(maxWidth: 280)
            .frame(maxWidth: .infinity)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Time"),
                    value: Formatters.duration(totals.duration),
                    unit: "",
                    symbol: "clock.fill"
                )
                MetricTile(
                    title: String(localized: "Steps"),
                    value: Formatters.steps(totals.steps),
                    unit: String(localized: "steps"),
                    symbol: "shoeprints.fill"
                )
            }

            ForEach(ActivityKind.allCases) { kind in
                if let stats = breakdown.byKind[kind], stats.calories > 1 {
                    HStack {
                        Label(kind.title, systemImage: kind.symbol)
                            .foregroundStyle(kind.color)
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(Formatters.calories(stats.calories)) kcal")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                    }
                    .padding(16)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }

            if days.count > 1 {
                dayList
            }

            if let comparison = ComparisonSource.comparison(
                .energy,
                goalPeriod: goalPeriod,
                selectedDay: selectedDay,
                days: days,
                model: model
            ) {
                PeriodComparisonCard(comparison: comparison, tint: SummaryRings.energyColor) { kcal in
                    (Formatters.calories(kcal), Formatters.energyUnit)
                }
            }
        }
        .coordinateSpace(name: "celebration-ring-space")
        .onPreferenceChange(CelebrationRingCenterPreferenceKey.self) { celebrationRingCenter = $0 }
        .celebrateGoals(
            tabs: [.energy],
            breakdown: breakdown,
            goalPeriod: goalPeriod,
            periodAnchor: celebrationPeriodAnchor,
            isCurrentPeriod: isCurrentPeriod,
            burstOrigin: celebrationRingCenter
        )
    }

    private var dayList: some View {
        let dailyGoal = Double(model.settings.energyGoal(.daily))
        let rows = days.sorted(by: >).map { ($0, model.health.metrics(on: $0).calories) }
        let maxValue = max(dailyGoal ?? 0, rows.map(\.1).max() ?? 0)
        return VStack(alignment: .leading, spacing: 12) {
            Text("By each day")
                .font(.headline)

            ForEach(rows, id: \.0) { day, kcal in
                HStack(spacing: 12) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated).day()))
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 64, alignment: .leading)
                    GeometryReader { proxy in
                        Capsule()
                            .fill(SummaryRings.energyColor.opacity(kcal >= dailyGoal ? 1 : 0.45))
                            .frame(width: max(4, proxy.size.width * kcal / max(maxValue, 1)))
                    }
                    .frame(height: 10)
                    Text(Formatters.calories(kcal))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .frame(width: 64, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).month().day())): \(Formatters.calories(kcal)) kilocalories")
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// Picks the day or week the comparison card shows, from the period in view.
@MainActor
private enum ComparisonSource {
    static func comparison(
        _ metric: ComparisonMetric,
        goalPeriod: GoalPeriod,
        selectedDay: Date,
        days: [Date],
        model: AppModel
    ) -> PeriodComparison? {
        let scope: PeriodComparison.Scope
        let date: Date
        switch goalPeriod {
        case .daily:
            scope = .day
            date = selectedDay
        case .weekly:
            scope = .week
            date = days.first ?? selectedDay
        case .monthly:
            return nil
        }
        return model.health.comparison(
            metric,
            scope: scope,
            containing: date,
            detection: model.settings.detection,
            weightKilograms: model.settings.weightKilograms
        )
    }
}

/// "By this point" card: the day or week's running total as a line, against
/// the usual running total in grey, with a message saying how it compares.
struct PeriodComparisonCard: View {
    let comparison: PeriodComparison
    let tint: Color
    /// Number and unit for a total, e.g. ("9.85", "km").
    let format: (Double) -> (value: String, unit: String)

    private struct Point: Identifiable {
        let id: String
        let series: String
        let x: Double
        let y: Double
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(comparison.verdict.message)
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            HStack(alignment: .top, spacing: 16) {
                legend(currentLabel, comparison.currentValue, color: tint)
                    .frame(maxWidth: .infinity, alignment: .leading)
                legend(String(localized: "Average"), comparison.averageValue, color: .secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            chart
                .frame(height: 170)

            Text(comparison.scope.averageCaption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private func legend(_ title: String, _ value: Double, color: Color) -> some View {
        let parts = format(value)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 9, height: 9)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(color)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(parts.value)
                    .font(.title.bold().monospacedDigit())
                Text(parts.unit)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }

    // MARK: Chart

    /// Hours for a day, days for a week.
    private var unitsPerSlot: Double {
        comparison.slotLength / (comparison.scope == .day ? 3600 : 86_400)
    }

    private var axisEnd: Double { Double(comparison.slotCount) * unitsPerSlot }

    /// Where the comparison is read: now, or the end of a finished period.
    private var markerX: Double {
        (comparison.nowPosition ?? Double(comparison.slotCount)) * unitsPerSlot
    }

    private var points: [Point] {
        var result: [Point] = []
        let marker = comparison.nowPosition ?? Double(comparison.slotCount)

        // Average, split at the marker so the part still to come is fainter.
        let averageAtMarker = comparison.averageValue
        result.append(Point(id: "a0", series: "averageBefore", x: 0, y: 0))
        for (index, value) in comparison.average.enumerated() {
            let position = Double(index + 1)
            if position < marker {
                result.append(Point(id: "a\(index + 1)", series: "averageBefore", x: position * unitsPerSlot, y: value))
            }
        }
        result.append(Point(id: "aMark", series: "averageBefore", x: markerX, y: averageAtMarker))
        if comparison.nowPosition != nil {
            result.append(Point(id: "aAfter", series: "averageAfter", x: markerX, y: averageAtMarker))
            for (index, value) in comparison.average.enumerated() where Double(index + 1) > marker {
                result.append(Point(id: "f\(index + 1)", series: "averageAfter", x: Double(index + 1) * unitsPerSlot, y: value))
            }
        }

        // This day or week, up to the marker.
        result.append(Point(id: "c0", series: "current", x: 0, y: 0))
        for (index, value) in comparison.current.enumerated() {
            let position = min(Double(index + 1), marker)
            result.append(Point(id: "c\(index + 1)", series: "current", x: position * unitsPerSlot, y: value))
        }
        return result
    }

    private var yMax: Double {
        max(comparison.average.last ?? 0, comparison.currentValue, 1) * 1.08
    }

    private var chart: some View {
        Chart {
            ForEach(points) { point in
                LineMark(
                    x: .value("Time", point.x),
                    y: .value("Total", point.y),
                    series: .value("Series", point.series)
                )
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: point.series == "current" ? 3.5 : 3, lineCap: .round, lineJoin: .round))
                .foregroundStyle(color(for: point.series))
            }

            RuleMark(x: .value("Now", markerX))
                .foregroundStyle(Color.secondary.opacity(0.35))
                .lineStyle(StrokeStyle(lineWidth: 2))

            PointMark(x: .value("Now", markerX), y: .value("Average", comparison.averageValue))
                .symbolSize(110)
                .foregroundStyle(Color(.systemGray3))
            PointMark(x: .value("Now", markerX), y: .value("Current", comparison.currentValue))
                .symbolSize(110)
                .foregroundStyle(tint)
        }
        .chartLegend(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...yMax)
        .chartXScale(domain: 0...axisEnd)
        .chartXAxis { xAxis }
    }

    private func color(for series: String) -> Color {
        switch series {
        case "current": tint
        case "averageBefore": Color(.systemGray3)
        default: Color(.systemGray5)
        }
    }

    @AxisContentBuilder
    private var xAxis: some AxisContent {
        switch comparison.scope {
        case .day:
            AxisMarks(values: [0.0, 6, 12, 18, 24]) { value in
                let hours = value.as(Double.self) ?? 0
                AxisTick(length: 6, stroke: StrokeStyle(lineWidth: 1.5))
                // Edge labels sit inside the chart so the last one isn't cut off.
                AxisValueLabel(anchor: hours == 0 ? .topLeading : hours == 24 ? .topTrailing : .top) {
                    Text(hourLabel(hours))
                }
            }
        case .week:
            AxisMarks(values: Array(stride(from: 0.5, through: 6.5, by: 1.0))) { value in
                AxisValueLabel(centered: true) {
                    if let day = value.as(Double.self) {
                        Text(weekdayLabel(day))
                    }
                }
            }
        }
    }

    private func hourLabel(_ hours: Double) -> String {
        let date = comparison.start.addingTimeInterval(hours * 3600)
        return date.formatted(.dateTime.hour())
    }

    private func weekdayLabel(_ day: Double) -> String {
        let date = StatsPeriod.sundayCalendar.date(byAdding: .day, value: Int(day), to: comparison.start) ?? comparison.start
        return date.formatted(.dateTime.weekday(.narrow))
    }

    // MARK: Labels

    private var currentLabel: String {
        switch comparison.scope {
        case .day:
            if Calendar.current.isDateInToday(comparison.start) { return String(localized: "Today") }
            return comparison.start.formatted(.dateTime.weekday(.abbreviated).day())
        case .week:
            if comparison.nowPosition != nil { return String(localized: "This week") }
            return String(localized: "Week of \(comparison.start.formatted(.dateTime.day().month(.abbreviated)))")
        }
    }

    private var accessibilityText: String {
        let current = format(comparison.currentValue)
        let average = format(comparison.averageValue)
        return String(localized: "\(comparison.verdict.message) \(currentLabel): \(current.value) \(current.unit). Average: \(average.value) \(average.unit).")
    }
}

/// Summary's Week view: each day as small concentric rings, one per mode,
/// filled against that mode's daily goal.
struct DailyRingsList: View {
    @Environment(AppModel.self) private var model
    let days: [Date]

    var body: some View {
        let tabs = SummaryRings.shownTabs(model.settings)
        VStack(alignment: .leading, spacing: 12) {
            Text("By each day")
                .font(.headline)

            ForEach(days.sorted(by: >), id: \.self) { day in
                let breakdown = model.health.stats(
                    on: day,
                    detection: model.settings.detection,
                    weightKilograms: model.settings.weightKilograms
                )
                let rings = tabs.map {
                    SummaryRings.ring(for: $0, settings: model.settings, breakdown: breakdown, goalPeriod: .daily)
                }
                HStack(spacing: 14) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated).day()))
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 64, alignment: .leading)
                    ConcentricRings(rings: rings)
                        .frame(width: 44, height: 44)
                    HStack(spacing: 6) {
                        ForEach(rings) { ring in
                            Capsule()
                                .fill(ring.color.opacity(ring.hasValue ? 1 : 0.18))
                                .frame(width: 6, height: 6 + 18 * min(max(ring.progress, 0), 1))
                                .frame(height: 24, alignment: .bottom)
                        }
                    }
                    Spacer()
                    Text("\(Formatters.steps(breakdown.totals.steps)) steps")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "\(day.formatted(.dateTime.weekday(.wide).month().day())): "
                        + rings.map { "\($0.title) \($0.detail)" }.joined(separator: ", ")
                )
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct CelebrationRingCenterPreferenceKey: PreferenceKey {
    static let defaultValue: CGPoint? = nil
    static func reduce(value: inout CGPoint?, nextValue: () -> CGPoint?) {
        value = nextValue() ?? value
    }
}

private extension View {
    func captureCelebrationRingCenter() -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: CelebrationRingCenterPreferenceKey.self,
                    value: CGPoint(x: proxy.frame(in: .named("celebration-ring-space")).midX,
                                   y: proxy.frame(in: .named("celebration-ring-space")).midY)
                )
            }
        )
    }
}
