import SwiftUI

struct StatsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.layoutDirection) private var layoutDirection
    var focus: StatsFocus = .summary

    // Period and date live in AppModel so every tab shows the same Daily /
    // Week / Month choice and the same selected day or week.
    private var selection: StatsSelection { model.selection }
    @State private var scrollPosition = ScrollPosition(edge: .top)
    /// False until this page has scrolled to the shared position, so its
    /// starting offset of 0 doesn't overwrite the saved one.
    @State private var restoredScroll = false
    /// How far the stats follow the finger during a sideways swipe.
    @State private var dragOffset: CGFloat = 0
    /// Only swipes slide the content; period or strip changes don't.
    @State private var isSwiping = false
    @State private var slideForward = true
    /// Bumped after each `prepare`. Results can also be filled in elsewhere
    /// without telling this view, so this makes it look again.
    @State private var preparedPasses = 0

    private var period: StatsPeriod {
        get { selection.period }
        nonmutating set { selection.period = newValue }
    }

    private var selectedDay: Date {
        get { selection.selectedDay }
        nonmutating set { selection.selectedDay = newValue }
    }

    private var weekOffset: Int {
        get { selection.weekOffset }
        nonmutating set { selection.weekOffset = newValue }
    }

    private var monthOffset: Int {
        get { selection.monthOffset }
        nonmutating set { selection.monthOffset = newValue }
    }

    private var selectedWeekStart: Date {
        get { selection.selectedWeekStart }
        nonmutating set { selection.selectedWeekStart = newValue }
    }

    private let pastWeekLimit = 52
    private let pastMonthLimit = 12
    /// Earlier months the Month strip offers, besides this one.
    private let pastMonthTiles = 3
    private var calendar: Calendar { StatsPeriod.sundayCalendar }

    private var displayedWeekStart: Date {
        weekStart(for: weekOffset)
    }

    private var weekdayDates: [Date] {
        StatsPeriod.daysInWeek(containing: displayedWeekStart)
    }

    private var selectedWeekEnd: Date {
        calendar.date(byAdding: .weekOfYear, value: 1, to: selectedWeekStart)
            ?? selectedWeekStart.addingTimeInterval(7 * 24 * 3600)
    }

    private var breakdown: ActivityStatsBreakdown {
        switch period {
        case .daily:
            model.health.stats(
                on: selectedDay,
                detection: model.settings.detection,
                weightKilograms: model.settings.weightKilograms
            )
        case .week:
            model.health.rangeStats(
                from: selectedWeekStart,
                to: selectedWeekEnd,
                detection: model.settings.detection,
                weightKilograms: model.settings.weightKilograms
            )
        case .month:
            model.health.monthStats(
                containing: selectedMonthStart,
                detection: model.settings.detection,
                weightKilograms: model.settings.weightKilograms
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ScreenTitle(focus.title)

                    CapsuleSegmentedPicker(
                        items: StatsPeriod.allCases,
                        selection: Bindable(selection).period,
                        title: \.title
                    )
                    .accessibilityLabel("Period")

                    switch period {
                    case .daily:
                        weekdayPager
                    case .week:
                        monthWeekPager
                    case .month:
                        monthPager
                    }

                    if focus == .summary, period == .daily, isReady,
                       Calendar.current.isDateInToday(selectedDay) {
                        // The race being trained for, or an event to train for.
                        if model.settings.activeRace != nil {
                            RaceCountdownCard()
                        } else {
                            RaceEventBanner()
                        }
                        InsightCards()
                        YearInReviewBanner()
                        // Only once there are 2 days in a row.
                        if model.stepStreak.current > 1 {
                            StepStreakCard()
                        }
                    }

                    Group {
                    if !isReady {
                        PeriodLoadingCard(period: period)
                    } else {
                        switch period {
                    case .daily:
                        content(
                            caption: selectedDay.formatted(.dateTime.weekday(.wide).month(.wide).day()),
                            totalsTitle: String(localized: "Activity"),
                            days: [selectedDay]
                        )
                    case .week:
                        content(
                            caption: selectedWeekCaption,
                            totalsTitle: selectedWeekStart == StatsPeriod.startOfWeek(containing: .now)
                                ? String(localized: "This week") : String(localized: "Week"),
                            days: StatsPeriod.daysInWeek(containing: selectedWeekStart)
                                .filter { !StatsPeriod.isFutureDay($0) }
                        )
                    case .month:
                        if focus == .summary {
                            monthWeekList
                        } else {
                            content(
                                caption: selectedMonthStart.formatted(.dateTime.month(.wide).year()),
                                totalsTitle: monthOffset == 0 ? String(localized: "This month") : String(localized: "Month"),
                                days: daysInSelectedMonth
                            )
                        }
                    }
                    }
                    }
                    .id(swipeKey)
                    .transition(swipeTransition)
                    .offset(x: dragOffset)
                    .contentShape(Rectangle())
                    .gesture(periodSwipe)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                .padding(.top, 8)
            }
            .clearsTabBar()
            .scrollPosition($scrollPosition)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top
            } action: { _, offset in
                guard restoredScroll else { return }
                selection.scrollOffset = max(0, offset)
            }
            .task {
                // Open where the last stats tab was scrolled to, once the
                // page has laid out its content.
                let target = selection.scrollOffset
                if target > 0 {
                    await Task.yield()
                    scrollPosition.scrollTo(y: target)
                    try? await Task.sleep(for: .milliseconds(50))
                }
                restoredScroll = true
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(focus.title)
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { await model.refresh() }
            .task(id: prepareID) {
                await model.health.prepare(
                    neededRanges,
                    detection: model.settings.detection,
                    weightKilograms: model.settings.weightKilograms
                )
                guard !Task.isCancelled else { return }
                preparedPasses += 1
            }
            .overlay {
                if model.health.isLoadingStats && model.health.dailyMetrics.isEmpty {
                    ProgressView("Reading Health…")
                        .padding(20)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    /// Date ranges the current view needs worked out before it can draw.
    private var neededRanges: [HealthKitService.DateRange] {
        let base: [HealthKitService.DateRange]
        switch period {
        case .daily:
            base = [HealthKitService.dayRange(selectedDay)]
        case .week:
            base = [HealthKitService.weekRange(selectedWeekStart)]
        case .month:
            base = focus == .summary
                ? HealthKitService.monthRanges(containing: selectedMonthStart)
                : [HealthKitService.monthRange(containing: selectedMonthStart)]
        }
        // Running, Jogging and Walk list each day in Week and Month; Summary
        // does in Week.
        let listsDays: Bool
        switch focus {
        case .kind: listsDays = period != .daily
        case .summary: listsDays = period == .week
        default: listsDays = false
        }
        var ranges = base
        // Running, Jogging and Walk compare the day or week with the ones
        // before it, which needs those sessions too.
        if case .kind = focus, let scope = comparisonScope {
            ranges.append(HealthKitService.comparisonRange(scope, containing: comparisonDate))
        }
        guard listsDays else { return ranges }
        return ranges + periodDays.map(HealthKitService.dayRange)
    }

    private var comparisonScope: PeriodComparison.Scope? {
        switch period {
        case .daily: .day
        case .week: .week
        case .month: nil
        }
    }

    private var comparisonDate: Date {
        period == .week ? selectedWeekStart : selectedDay
    }

    private var periodDays: [Date] {
        switch period {
        case .daily: [selectedDay]
        case .week: StatsPeriod.daysInWeek(containing: selectedWeekStart).filter { !StatsPeriod.isFutureDay($0) }
        case .month: daysInSelectedMonth
        }
    }

    private var isReady: Bool {
        _ = preparedPasses
        return model.health.isPrepared(
            neededRanges,
            detection: model.settings.detection,
            weightKilograms: model.settings.weightKilograms
        )
    }

    private struct PrepareID: Hashable {
        let period: StatsPeriod
        let day: Date
        let week: Date
        let month: Int
        let detection: ActivityDetectionSettings
        let weight: Double
        let version: Int
    }

    private var prepareID: PrepareID {
        PrepareID(
            period: period,
            day: selectedDay,
            week: selectedWeekStart,
            month: monthOffset,
            detection: model.settings.detection,
            weight: model.settings.weightKilograms,
            version: model.health.preparedVersion
        )
    }

    /// True when Daily / Week / Month is showing the live current period (not history).
    private var isViewingCurrentPeriod: Bool {
        StatsPeriod.isViewingCurrentPeriod(
            period,
            selectedDay: selectedDay,
            selectedWeekStart: selectedWeekStart,
            monthOffset: monthOffset,
            calendar: calendar
        )
    }

    /// Calendar anchor for the period currently on screen (today / selected week / month).
    private var celebrationPeriodAnchor: Date {
        switch period {
        case .daily:
            calendar.startOfDay(for: selectedDay)
        case .week:
            selectedWeekStart
        case .month:
            monthStart(for: monthOffset)
        }
    }

    /// The screen body for this tab's focus. `days` are the days in the
    /// period (up to today). Goals come from the period's own goal.
    @ViewBuilder
    private func content(caption: String, totalsTitle: String, days: [Date]) -> some View {
        let current = isViewingCurrentPeriod
        let anchor = celebrationPeriodAnchor
        switch focus {
        case .summary:
            StatsBreakdownStack(
                breakdown: breakdown,
                caption: caption,
                showHero: period == .daily,
                isMonth: period != .daily,
                goalPeriod: GoalPeriod(period),
                totalsTitle: totalsTitle,
                days: days,
                isCurrentPeriod: current,
                celebrationPeriodAnchor: anchor
            )
        case .kind(let kind):
            KindFocusStack(
                kind: kind,
                breakdown: breakdown,
                caption: caption,
                goalPeriod: GoalPeriod(period),
                days: days,
                selectedDay: selectedDay,
                isCurrentPeriod: current,
                celebrationPeriodAnchor: anchor
            )
        case .energy:
            EnergyFocusStack(
                breakdown: breakdown,
                caption: caption,
                days: days,
                goalPeriod: GoalPeriod(period),
                selectedDay: selectedDay,
                isCurrentPeriod: current,
                celebrationPeriodAnchor: anchor
            )
        case .sleep:
            SleepFocusStack(
                period: period,
                caption: caption,
                days: days,
                selectedDay: selectedDay
            )
        case .race:
            // Race has its own screen, `RaceTabView`.
            EmptyView()
        case .steps:
            StepsFocusStack(
                breakdown: breakdown,
                caption: caption,
                days: days,
                goalPeriod: GoalPeriod(period),
                selectedDay: selectedDay,
                isCurrentPeriod: current,
                celebrationPeriodAnchor: anchor
            )
        }
    }

    /// Days of the month shown in Month, up to today.
    private var daysInSelectedMonth: [Date] {
        let cal = Calendar.current
        guard let month = cal.dateInterval(of: .month, for: selectedMonthStart) else { return [] }
        var days: [Date] = []
        var day = month.start
        while day < month.end, !StatsPeriod.isFutureDay(day) {
            days.append(day)
            day = cal.date(byAdding: .day, value: 1, to: day) ?? month.end
        }
        return days
    }

    private var selectedWeekCaption: String {
        let format = Date.FormatStyle().month(.abbreviated).day()
        let last = calendar.date(byAdding: .day, value: 6, to: selectedWeekStart) ?? selectedWeekStart
        return "\(selectedWeekStart.formatted(format)) – \(last.formatted(format))"
    }

    private var monthWeekList: some View {
        let totals = breakdown.totals
        let weeks = model.health.weekSummaries(
            inMonthOf: selectedMonthStart,
            detection: model.settings.detection,
            weightKilograms: model.settings.weightKilograms
        ).sorted { $0.start > $1.start }

        let caption = selectedMonthStart.formatted(.dateTime.month(.wide).year())
        return VStack(alignment: .leading, spacing: 16) {
            CaptionShareRow(
                caption: caption,
                content: breakdown.isEmpty ? nil : ShareCards.summary(
                    caption: caption,
                    breakdown: breakdown,
                    goalPeriod: .monthly,
                    settings: model.settings
                )
            )

            HealthAccessBanner(isEmpty: breakdown.isEmpty)

            SummaryRings(breakdown: breakdown, goalPeriod: .monthly)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Distance"),
                    value: Formatters.distanceValue(totals.distanceMeters, metric: model.settings.usesMetric),
                    unit: Formatters.distanceUnit(totals.distanceMeters, metric: model.settings.usesMetric),
                    symbol: "point.bottomleft.forward.to.point.topright.scurvepath"
                )
                MetricTile(
                    title: String(localized: "Steps"),
                    value: Formatters.steps(totals.steps),
                    unit: String(localized: "steps"),
                    symbol: "shoeprints.fill"
                )
                MetricTile(
                    title: String(localized: "Energy"),
                    value: Formatters.calories(totals.calories),
                    unit: Formatters.energyUnit,
                    symbol: "flame.fill"
                )
                MetricTile(
                    title: String(localized: "Time"),
                    value: Formatters.duration(totals.duration),
                    unit: "",
                    symbol: "clock.fill"
                )
            }

            ForEach(weeks) { week in
                Button {
                    open(week: week.start)
                } label: {
                    MonthWeekTile(summary: week, metric: model.settings.usesMetric)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// From a Month tile: show that week in the Week tab (the week strip
    /// stays on the same month).
    private func open(week start: Date) {
        selectedWeekStart = start
        period = .week
        ensureCoverage(of: start)
    }

    // MARK: - Swipe the stats to change day or week

    /// Swiping the stats (ring to chart) sideways moves to the next or
    /// previous day in Daily, or week in Week. The stats follow the finger,
    /// then slide out as the next day or week slides in.
    private var periodSwipe: HorizontalPanGesture {
        // The finger's movement comes in screen points. In right-to-left
        // languages the strips run the other way, so later days are to the
        // left and a swipe to the right moves forward.
        let forwardSign: CGFloat = layoutDirection == .rightToLeft ? 1 : -1
        return HorizontalPanGesture { translation in
            // Resist when there's nothing further that way (today, or the
            // oldest day or week shown).
            let canMove = target(for: translation * forwardSign > 0 ? 1 : -1) != nil
            dragOffset = translation * (canMove ? 0.6 : 0.15)
        } onEnded: { translation, velocity in
            let projected = translation + velocity * 0.2
            let delta = projected * forwardSign > 0 ? 1 : -1
            guard abs(projected) > 80, let apply = target(for: delta) else {
                withAnimation(.snappy) { dragOffset = 0 }
                return
            }
            slideForward = delta > 0
            isSwiping = true
            withAnimation(.snappy(duration: 0.3)) {
                dragOffset = 0
                apply()
            } completion: {
                isSwiping = false
            }
        }
    }

    /// Changes with the day or week shown, so a swipe swaps the stats view.
    private var swipeKey: String {
        switch period {
        case .daily: "day-\(selectedDay.timeIntervalSinceReferenceDate)"
        case .week: "week-\(selectedWeekStart.timeIntervalSinceReferenceDate)"
        case .month: "month-\(monthOffset)"
        }
    }

    private var swipeTransition: AnyTransition {
        guard isSwiping else { return .identity }
        return .push(from: slideForward ? .trailing : .leading)
    }

    /// What moving one day or week does; +1 is later, -1 earlier. Nil at
    /// today and at the oldest week or month the strips show.
    private func target(for delta: Int) -> (() -> Void)? {
        switch period {
        case .daily:
            guard let day = calendar.date(byAdding: .day, value: delta, to: selectedDay),
                  !StatsPeriod.isFutureDay(day) else { return nil }
            let weeks = calendar.dateComponents(
                [.weekOfYear],
                from: StatsPeriod.startOfWeek(containing: .now),
                to: StatsPeriod.startOfWeek(containing: day)
            ).weekOfYear ?? 0
            guard weeks >= -pastWeekLimit else { return nil }
            return {
                selectedDay = day
                // The strip follows; keeping the weekday leaves `day` selected.
                if weeks != weekOffset { weekOffset = weeks }
            }
        case .week:
            guard let start = calendar.date(byAdding: .weekOfYear, value: delta, to: selectedWeekStart),
                  start <= StatsPeriod.startOfWeek(containing: .now) else { return nil }
            // A week that spans two months shows in both; stay on this month
            // while it does, then move with the week.
            let contains: (Int) -> Bool = {
                StatsPeriod.weekStarts(inMonthOf: monthStart(for: $0)).contains(start)
            }
            let offset = contains(monthOffset) ? monthOffset : monthOffset + delta
            guard offset >= -pastMonthLimit, offset <= 0, contains(offset) else { return nil }
            return {
                selectedWeekStart = start
                if offset != monthOffset { monthOffset = offset }
            }
        case .month:
            let offset = monthOffset + delta
            guard offset >= -pastMonthTiles, offset <= 0 else { return nil }
            return { selectMonth(offset) }
        }
    }

    // MARK: - Daily: day strip, swipe for weeks

    private var weekRangeCaption: String {
        guard let first = weekdayDates.first, let last = weekdayDates.last else { return String(localized: "This week") }
        if weekOffset == 0 {
            return String(localized: "This week")
        }
        let format = Date.FormatStyle().month(.abbreviated).day()
        return "\(first.formatted(format)) – \(last.formatted(format))"
    }

    private var weekdayPager: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(weekRangeCaption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            TabView(selection: Bindable(selection).weekOffset) {
                ForEach(-pastWeekLimit...0, id: \.self) { offset in
                    WeekDayStrip(
                        tint: focus.color,
                        onTint: focus.onColor,
                        dates: StatsPeriod.daysInWeek(containing: weekStart(for: offset)),
                        selectedDay: Bindable(selection).selectedDay
                    )
                    .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 64)
            .onChange(of: weekOffset) { _, _ in
                alignSelectedDayToWeek()
                ensureCoverage(of: displayedWeekStart)
            }
        }
        .accessibilityHint("Swipe left or right to change week")
    }

    private func weekStart(for offset: Int) -> Date {
        calendar.date(
            byAdding: .weekOfYear,
            value: offset,
            to: StatsPeriod.startOfWeek(containing: .now)
        ) ?? StatsPeriod.startOfWeek(containing: .now)
    }

    private func alignSelectedDayToWeek() {
        let days = weekdayDates
        let weekday = calendar.component(.weekday, from: selectedDay)
        if let match = days.first(where: { calendar.component(.weekday, from: $0) == weekday }),
           !StatsPeriod.isFutureDay(match) {
            selectedDay = match
            return
        }
        selectedDay = days.last { !StatsPeriod.isFutureDay($0) } ?? calendar.startOfDay(for: .now)
    }

    // MARK: - Week: week chips for a month, swipe for months

    private func monthStart(for offset: Int) -> Date {
        let current = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
        return Calendar.current.date(byAdding: .month, value: offset, to: current) ?? current
    }

    private var monthCaption: String {
        monthOffset == 0
            ? String(localized: "This month")
            : monthStart(for: monthOffset).formatted(.dateTime.month(.wide).year())
    }

    private var selectedMonthStart: Date { monthStart(for: monthOffset) }

    // MARK: - Month: this month and the few before it

    private var monthPager: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(monthCaption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            MonthStrip(
                tint: focus.color,
                onTint: focus.onColor,
                monthStarts: (-pastMonthTiles...0).map(monthStart(for:)),
                selectedMonthStart: selectedMonthStart
            ) { start in
                if let offset = (-pastMonthTiles...0).first(where: { monthStart(for: $0) == start }) {
                    selectMonth(offset)
                }
            }
            .frame(height: 64)
        }
        .onAppear {
            // Week can reach further back than the Month strip.
            if monthOffset < -pastMonthTiles { selectMonth(0) }
        }
    }

    /// Shows that month in Month, and keeps Week on the same month.
    private func selectMonth(_ offset: Int) {
        monthOffset = offset
        alignSelectedWeekToMonth()
        ensureCoverage(of: monthStart(for: offset))
    }

    private var monthWeekPager: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(monthCaption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            TabView(selection: Bindable(selection).monthOffset) {
                ForEach(-pastMonthLimit...0, id: \.self) { offset in
                    MonthWeekStrip(
                        tint: focus.color,
                        onTint: focus.onColor,
                        // Every week of the month, so this month's tiles keep
                        // their size; weeks still to come are greyed out.
                        weekStarts: StatsPeriod.weekStarts(
                            inMonthOf: monthStart(for: offset),
                            includingFuture: true
                        ),
                        selectedWeekStart: Bindable(selection).selectedWeekStart
                    )
                    .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 64)
            .onChange(of: monthOffset) { _, _ in
                alignSelectedWeekToMonth()
            }
            .onChange(of: selectedWeekStart) { _, start in
                ensureCoverage(of: start)
            }
        }
        .accessibilityHint("Swipe left or right to change month")
    }

    /// Keeps the same week number when swiping months, or the last week
    /// available (the current week for this month).
    private func alignSelectedWeekToMonth() {
        let weeks = StatsPeriod.weekStarts(inMonthOf: monthStart(for: monthOffset))
        guard !weeks.contains(selectedWeekStart), let last = weeks.last else { return }
        let previous = monthOffset < 0 ? StatsPeriod.weekStarts(inMonthOf: monthStart(for: monthOffset + 1)) : []
        if let index = previous.firstIndex(of: selectedWeekStart), index < weeks.count {
            selectedWeekStart = weeks[index]
        } else {
            selectedWeekStart = last
        }
    }

    private func ensureCoverage(of date: Date) {
        Task {
            await model.health.ensureCoverage(
                of: date,
                weightKilograms: model.settings.weightKilograms
            )
        }
    }
}

private struct MonthStrip: View {
    let tint: Color
    let onTint: Color
    let monthStarts: [Date]
    let selectedMonthStart: Date
    let select: (Date) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(monthStarts, id: \.self) { start in
                let isSelected = start == selectedMonthStart
                Button {
                    select(start)
                } label: {
                    VStack(spacing: 4) {
                        Text(start.formatted(.dateTime.year()))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Text(start.formatted(.dateTime.month(.abbreviated)))
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(isSelected ? onTint : Color.primary)
                    .background(
                        isSelected ? tint : Color.primary.opacity(0.06),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(start.formatted(.dateTime.month(.wide).year()))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

private struct MonthWeekStrip: View {
    let tint: Color
    let onTint: Color
    let weekStarts: [Date]
    @Binding var selectedWeekStart: Date

    private var calendar: Calendar { StatsPeriod.sundayCalendar }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(weekStarts.enumerated()), id: \.element) { index, start in
                let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
                let isFuture = StatsPeriod.isFutureDay(start)
                let isSelected = !isFuture && start == selectedWeekStart
                Button {
                    selectedWeekStart = start
                } label: {
                    VStack(spacing: 4) {
                        Text("Week \(index + 1)")
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text("\(start.formatted(.dateTime.day()))–\(end.formatted(.dateTime.day()))")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(
                        isFuture
                            ? Color.primary.opacity(0.28)
                            : isSelected ? onTint : Color.primary
                    )
                    .background(
                        isSelected
                            ? tint
                            : Color.primary.opacity(isFuture ? 0 : 0.06),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isFuture)
                .accessibilityLabel(
                    "Week of \(start.formatted(.dateTime.month(.wide).day()))"
                )
                .accessibilityHidden(isFuture)
            }
        }
    }
}

private struct WeekDayStrip: View {
    let tint: Color
    let onTint: Color
    let dates: [Date]
    @Binding var selectedDay: Date

    private var calendar: Calendar { StatsPeriod.sundayCalendar }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(dates, id: \.self) { date in
                let isFuture = StatsPeriod.isFutureDay(date)
                let isSelected = !isFuture && calendar.isDate(date, inSameDayAs: selectedDay)
                Button {
                    selectedDay = date
                } label: {
                    VStack(spacing: 4) {
                        Text(date.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption.weight(.semibold))
                        Text(isFuture ? " " : date.formatted(.dateTime.day()))
                            .font(.subheadline.weight(.bold).monospacedDigit())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(
                        isFuture
                            ? Color.primary.opacity(0.28)
                            : isSelected ? onTint : Color.primary
                    )
                    .background(
                        isSelected
                            ? tint
                            : Color.primary.opacity(isFuture ? 0 : 0.06),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isFuture)
                .accessibilityLabel(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                .accessibilityHidden(isFuture)
            }
        }
    }
}

private struct MonthWeekTile: View {
    let summary: WeekSummary
    let metric: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(rangeLabel)
                        .font(.headline)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }

            HStack {
                labeledValue(String(localized: "Steps"), Formatters.steps(summary.steps))
                Spacer()
                labeledValue(
                    String(localized: "Distance"),
                    Formatters.distance(summary.distanceMeters, metric: metric)
                )
                Spacer()
                labeledValue(String(localized: "Time"), Formatters.duration(summary.duration))
            }

            if summary.sessionCount > 0 {
                Text(kindLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            } else if !summary.hasActivity {
                Text("No activity")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var rangeLabel: String {
        let format = Date.FormatStyle().month(.abbreviated).day()
        return "\(summary.start.formatted(format)) – \(summary.end.formatted(format))"
    }

    private var subtitle: String {
        let sessions = String(localized: "\(summary.sessionCount) sessions")
        if summary.isCurrent {
            return summary.sessionCount > 0 ? String(localized: "This week · \(sessions)") : String(localized: "This week")
        }
        return sessions
    }

    private var kindLabel: String {
        ActivityKind.allCases.compactMap { kind in
            guard let count = summary.kindCounts[kind], count > 0 else { return nil }
            return String(localized: "\(count) \(kind.title.lowercased())")
        }
        .joined(separator: " · ")
    }

    private func labeledValue(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
        }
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
                    value: CGPoint(
                        x: proxy.frame(in: .named("celebration-ring-space")).midX,
                        y: proxy.frame(in: .named("celebration-ring-space")).midY
                    )
                )
            }
        )
    }
}

/// Shown at the top of every stats tab when Health can't be read.
struct HealthAccessBanner: View {
    @Environment(AppModel.self) private var model
    let isEmpty: Bool

    var body: some View {
        if !model.health.isAvailable {
            PermissionBanner(
                title: String(localized: "Apple Health unavailable"),
                detail: String(localized: "Walk, jog, and run stats are read from Health on this iPhone.")
            )
        } else if model.health.accessLikelyMissing {
            PermissionBanner(
                title: String(localized: "No Health data"),
                detail: String(localized: "RunCheck can't read any steps or workouts. In Health, tap your profile, then Apps → RunCheck, and turn on all categories."),
                actionTitle: String(localized: "Open Health")
            ) {
                model.health.openHealthApp()
            }
        } else if isEmpty && model.health.todaySteps == 0 && !model.health.isAuthorized {
            PermissionBanner(
                title: String(localized: "Connect Apple Health"),
                detail: model.health.lastError
                    ?? String(localized: "Allow Steps, Distance, Energy, and Workouts so Stats can fill in."),
                isWorking: model.health.isRequesting
            ) {
                Task {
                    await model.health.requestAuthorization()
                    await model.refresh()
                }
            }
        }
    }
}

private struct StatsBreakdownStack: View {
    @Environment(AppModel.self) private var model
    let breakdown: ActivityStatsBreakdown
    let caption: String
    let showHero: Bool
    let isMonth: Bool
    var goalPeriod: GoalPeriod = .daily
    var totalsTitle: String = String(localized: "Activity")
    /// Days of the week so far, for the Week view's By each day list.
    var days: [Date] = []
    var isCurrentPeriod: Bool = true
    var celebrationPeriodAnchor: Date = GoalPeriod.celebrationAnchor(.daily)
    @State private var celebrationRingCenter: CGPoint?

    private var kindsWithData: [ActivityKind] {
        ActivityKind.allCases.filter { kind in
            // A card only shows with at least one real session; a few minutes
            // of movement during the day don't earn one.
            (breakdown.byKind[kind] ?? ActivityKindStats()).count > 0
        }
    }


    var body: some View {
        VStack(spacing: 20) {
            CaptionShareRow(
                caption: caption,
                content: breakdown.isEmpty ? nil : ShareCards.summary(
                    caption: caption,
                    breakdown: breakdown,
                    goalPeriod: goalPeriod,
                    settings: model.settings
                )
            )

            HealthAccessBanner(isEmpty: breakdown.isEmpty)

            if showHero {
                dayHero
            } else {
                SummaryRings(breakdown: breakdown, goalPeriod: goalPeriod)
                    .captureCelebrationRingCenter()
            }

            totalsCard

            ForEach(kindsWithData) { kind in
                let sessions = breakdown.sessions.filter { $0.kind == kind }.sorted { $0.start > $1.start }
                NavigationLink {
                    // One session opens straight to its details; more open the list.
                    if sessions.count == 1, let only = sessions.first {
                        SessionDetailView(session: only, metric: model.settings.usesMetric)
                    } else {
                        KindSessionsView(
                            kind: kind,
                            caption: caption,
                            sessions: sessions,
                            metric: model.settings.usesMetric
                        )
                    }
                } label: {
                    KindStatsCard(
                        kind: kind,
                        stats: breakdown.byKind[kind] ?? ActivityKindStats(),
                        metric: model.settings.usesMetric
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if goalPeriod == .weekly && days.count > 1 {
                DailyRingsList(days: days)
            }

            Text(paceFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .coordinateSpace(name: "celebration-ring-space")
        .onPreferenceChange(CelebrationRingCenterPreferenceKey.self) { celebrationRingCenter = $0 }
        .celebrateGoals(
            tabs: SummaryRings.shownTabs(model.settings),
            breakdown: breakdown,
            goalPeriod: goalPeriod,
            periodAnchor: celebrationPeriodAnchor,
            isCurrentPeriod: isCurrentPeriod,
            burstOrigin: celebrationRingCenter
        )
    }

    private var paceFootnote: String {
        let walk = String(format: "%.0f", model.settings.jogMinSpeedKmh)
        let run = String(format: "%.0f", model.settings.runMinSpeedKmh)
        let walkMin = String(format: "%.0f", model.settings.walkMinSessionMinutes)
        let jogMin = String(format: "%.0f", model.settings.jogMinSessionMinutes)
        let runMin = String(format: "%.0f", model.settings.runMinSessionMinutes)
        return String(localized: "Walk is under \(walk) km/h, jog is \(walk)–\(run) km/h, run is over \(run) km/h. Sessions list steady walks over \(walkMin) min — not indoor wandering — plus jogs over \(jogMin) min and runs over \(runMin) min. Casual movement still counts in the tiles when there is data.")
    }

    private var dayHero: some View {
        VStack(spacing: 16) {
            SummaryRings(breakdown: breakdown, goalPeriod: .daily)
                .captureCelebrationRingCenter()

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Distance"),
                    value: Formatters.distanceValue(breakdown.day.distanceMeters, metric: model.settings.usesMetric),
                    unit: Formatters.distanceUnit(breakdown.day.distanceMeters, metric: model.settings.usesMetric),
                    symbol: "point.bottomleft.forward.to.point.topright.scurvepath"
                )
                MetricTile(
                    title: String(localized: "Energy"),
                    value: Formatters.calories(breakdown.day.calories),
                    unit: Formatters.energyUnit,
                    symbol: "flame.fill"
                )
            }
        }
    }

    private var totalsCard: some View {
        let totals = breakdown.totals
        return VStack(alignment: .leading, spacing: 14) {
            Text(totalsTitle)
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Steps"),
                    value: Formatters.steps(totals.steps),
                    unit: String(localized: "steps"),
                    symbol: "shoeprints.fill"
                )
                MetricTile(
                    title: String(localized: "Time"),
                    value: Formatters.duration(totals.duration),
                    unit: "",
                    symbol: "clock.fill"
                )
                if isMonth {
                    MetricTile(
                        title: String(localized: "Distance"),
                        value: Formatters.distanceValue(totals.distanceMeters, metric: model.settings.usesMetric),
                        unit: Formatters.distanceUnit(totals.distanceMeters, metric: model.settings.usesMetric),
                        symbol: "point.bottomleft.forward.to.point.topright.scurvepath"
                    )
                    MetricTile(
                        title: String(localized: "Energy"),
                        value: Formatters.calories(totals.calories),
                        unit: Formatters.energyUnit,
                        symbol: "flame.fill"
                    )
                }
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

}

private struct KindStatsCard: View {
    let kind: ActivityKind
    let stats: ActivityKindStats
    let metric: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: kind.symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(kind.color)
                    .frame(width: 44, height: 44)
                    .background(kind.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title)
                        .font(.headline)
                    if stats.count > 1 {
                        Text("\(stats.count) sessions")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text(Formatters.distance(stats.distanceMeters, metric: metric))
                    .font(.title3.weight(.bold).monospacedDigit())
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }

            HStack {
                labeledValue(String(localized: "Time"), Formatters.duration(stats.duration))
                Spacer()
                labeledValue(String(localized: "Speed"), Formatters.speed(averageSpeedKmh, metric: metric))
                Spacer()
                labeledValue(String(localized: "Energy"), String(localized: "\(Formatters.calories(stats.calories)) kcal"))
            }
            .font(.subheadline.monospacedDigit())
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var averageSpeedKmh: Double? {
        guard stats.duration > 0, stats.distanceMeters > 1 else { return nil }
        return stats.distanceMeters / stats.duration * 3.6
    }

    private func labeledValue(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
        }
    }
}

struct HealthSessionRow: View {
    @Environment(AppModel.self) private var model
    let session: HealthActivitySession
    let metric: Bool

    private var isPersonalBest: Bool {
        let shown = PersonalBestKind.shown(metric: metric)
        return model.settings.personalBests.records(setBy: session).contains { shown.contains($0.kind) }
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: session.kind.symbol)
                .font(.title3)
                .foregroundStyle(session.kind.color)
                .frame(width: 40, height: 40)
                .background(session.kind.color.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                // Lists show one kind at a time, so the date says more than
                // repeating "Running" on every row.
                HStack(spacing: 6) {
                    Text(session.start.formatted(.dateTime.day().month(.abbreviated)))
                        .font(.headline)
                    if isPersonalBest {
                        Image(systemName: "trophy.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                            .accessibilityLabel("Personal best")
                    }
                }
                Text(session.start.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(Formatters.distance(session.distanceMeters, metric: metric))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                Text(Formatters.duration(session.duration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.forward")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

/// Shown while a period's stats are worked out. It waits a moment before
/// appearing so quick loads don't flash a spinner.
private struct PeriodLoadingCard: View {
    let period: StatsPeriod
    @State private var visible = false

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(16)
        .frame(minHeight: 120)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .opacity(visible ? 1 : 0)
        .task {
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeIn(duration: 0.15)) { visible = true }
        }
    }

    private var message: String {
        switch period {
        case .daily: String(localized: "Loading this day…")
        case .week: String(localized: "Loading this week…")
        case .month: String(localized: "Loading this month…")
        }
    }
}

/// Opened from a Summary card: that kind's sessions for the selected period.
private struct KindSessionsView: View {
    let kind: ActivityKind
    let caption: String
    let sessions: [HealthActivitySession]
    let metric: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(caption)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(sessions) { session in
                        NavigationLink {
                            SessionDetailView(session: session, metric: metric)
                        } label: {
                            HealthSessionRow(session: session, metric: metric)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .clearsTabBar()
        .background(Color(.systemGroupedBackground))
        .navigationTitle(String(localized: "\(kind.title) sessions: \(sessions.count)"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

/// A sideways pan that leaves vertical drags to the scroll view around it.
/// A SwiftUI `DragGesture` inside a `ScrollView` takes the touch from the
/// scroll view on iOS 18, so this uses UIKit's pan recogniser, which only
/// starts when the drag is mostly sideways and runs alongside scrolling.
struct HorizontalPanGesture: UIGestureRecognizerRepresentable {
    /// Horizontal distance moved so far.
    var onChanged: (CGFloat) -> Void
    /// Horizontal distance and speed (points per second) when let go.
    var onEnded: (CGFloat, CGFloat) -> Void

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let translation = recognizer.translation(in: recognizer.view).x
        switch recognizer.state {
        case .began, .changed:
            onChanged(translation)
        case .ended:
            onEnded(translation, recognizer.velocity(in: recognizer.view).x)
        case .cancelled, .failed:
            onEnded(0, 0)
        default:
            break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            // Judge by how far the finger has moved; speed can still be
            // near zero at this point.
            var movement = pan.translation(in: pan.view)
            if movement == .zero { movement = pan.velocity(in: pan.view) }
            return abs(movement.x) > abs(movement.y) * 1.2
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
