import SwiftUI

/// A year of walking, jogging, running and sleep (issue #34). Opened from
/// the Summary card in December and January, and from You.
struct YearInReviewView: View {
    @Environment(AppModel.self) private var model
    @State private var year: Int

    init(year: Int = YearInReview.defaultYear()) {
        _year = State(initialValue: year)
    }

    private var metric: Bool { model.settings.usesMetric }
    private var thisYear: Int { Calendar.current.component(.year, from: .now) }
    private var review: YearInReview? { model.yearReviews[year] }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                CapsuleSegmentedPicker(
                    items: [YearChoice(year: thisYear - 1), YearChoice(year: thisYear)],
                    selection: Binding(get: { YearChoice(year: year) }, set: { year = $0.year }),
                    title: { $0.year.formatted(.number.grouping(.never)) }
                )
                .accessibilityLabel("Year")

                if let review, !review.isEmpty {
                    content(review)
                } else if review == nil || model.loadingYears.contains(year) {
                    loadingCard
                } else {
                    emptyCard
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .clearsTabBar()
        .background(Color(.systemGroupedBackground))
        .navigationTitle(String(localized: "Year in Review"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            if let review, !review.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareCardButton(content: ShareCards.yearInReview(review, settings: model.settings))
                        .labelStyle(.iconOnly)
                }
            }
        }
        .refreshable { await model.loadYearInReview(year, force: true) }
        .task(id: year) {
            await model.loadYearInReview(year)
            await model.updatePersonalBests()
        }
    }

    // MARK: Content

    private func content(_ review: YearInReview) -> some View {
        VStack(spacing: 20) {
            hero(review)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(
                    title: String(localized: "Distance"),
                    value: Formatters.distanceValue(review.distanceMeters, metric: metric),
                    unit: Formatters.distanceUnit(review.distanceMeters, metric: metric),
                    symbol: "point.bottomleft.forward.to.point.topright.scurvepath"
                )
                MetricTile(
                    title: String(localized: "Energy"),
                    value: Formatters.calories(review.calories),
                    unit: Formatters.energyUnit,
                    symbol: "flame.fill"
                )
                MetricTile(
                    title: String(localized: "Active days"),
                    value: review.activeDays.formatted(),
                    unit: "",
                    symbol: "calendar"
                )
                MetricTile(
                    title: String(localized: "Step goal met"),
                    value: review.daysAtStepGoal.formatted(),
                    unit: String(localized: "days"),
                    symbol: "checkmark.circle.fill"
                )
            }

            kindsCard(review)
            highlightsCard(review)
            if review.nightsWithSleep > 0 {
                sleepCard(review)
            }
        }
    }

    private func hero(_ review: YearInReview) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text("Your \(review.year.formatted(.number.grouping(.never)))")
            } icon: {
                Image(systemName: "sparkles")
            }
            .font(.headline)
            .foregroundStyle(Palette.accent)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Formatters.steps(review.steps))
                    .font(.system(size: 48, weight: .bold, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("steps")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(rangeText(review))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if review.activeDays > 0 {
                Text("That's \(Formatters.steps(review.steps / max(1, review.activeDays))) steps a day on average.")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func kindsCard(_ review: YearInReview) -> some View {
        let kinds = [ActivityKind.run, .jog, .walk].filter { (review.byKind[$0]?.distanceMeters ?? 0) > 1 }
        return Group {
            if !kinds.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Walking, jogging and running")
                        .font(.headline)
                    ForEach(kinds) { kind in
                        let total = review.byKind[kind] ?? .init(sessions: 0, distanceMeters: 0, duration: 0)
                        HStack(spacing: 12) {
                            Image(systemName: kind.symbol)
                                .foregroundStyle(kind.color)
                                .frame(width: 36, height: 36)
                                .background(kind.color.opacity(0.15), in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title)
                                    .font(.subheadline.weight(.semibold))
                                Text("Sessions: \(total.sessions)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(Formatters.distance(total.distanceMeters, metric: metric))
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                Text(Formatters.sleepDuration(total.duration))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
        }
    }

    private func highlightsCard(_ review: YearInReview) -> some View {
        let bestsThisYear = model.settings.personalBests.records.filter {
            Calendar.current.component(.year, from: $0.date) == review.year
                && PersonalBestKind.shown(metric: metric).contains($0.kind)
        }
        return VStack(alignment: .leading, spacing: 14) {
            Text("Highlights")
                .font(.headline)
            if let session = review.longestSession {
                row(
                    symbol: session.kind.symbol,
                    tint: session.kind.color,
                    title: session.kind == .run ? String(localized: "Longest run") : String(localized: "Longest jog"),
                    value: Formatters.distance(session.distanceMeters, metric: metric),
                    detail: session.date.formatted(.dateTime.day().month(.abbreviated))
                )
            }
            if let month = review.bestMonth {
                row(
                    symbol: "calendar",
                    tint: Palette.steps,
                    title: String(localized: "Best month"),
                    value: month.month.formatted(.dateTime.month(.wide)),
                    detail: String(localized: "\(Formatters.steps(month.steps)) steps")
                )
            }
            if let weekday = review.busiestWeekday {
                row(
                    symbol: "chart.bar.fill",
                    tint: Palette.steps,
                    title: String(localized: "Most active day"),
                    value: weekdayName(weekday.weekday),
                    detail: String(localized: "\(Formatters.steps(weekday.averageSteps)) steps on average")
                )
            }
            if review.bestStepStreak > 1 {
                row(
                    symbol: "flame.fill",
                    tint: .orange,
                    title: String(localized: "Longest step streak"),
                    value: String(localized: "\(review.bestStepStreak) days"),
                    detail: nil
                )
            }
            if !bestsThisYear.isEmpty {
                NavigationLink {
                    PersonalBestsView()
                } label: {
                    row(
                        symbol: "trophy.fill",
                        tint: .yellow,
                        title: String(localized: "Personal bests set"),
                        value: bestsThisYear.count.formatted(),
                        detail: nil,
                        chevron: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func sleepCard(_ review: YearInReview) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Sleep")
                .font(.headline)
            if let average = review.averageSleep {
                row(
                    symbol: "bed.double.fill",
                    tint: Palette.sleep,
                    title: String(localized: "Average night"),
                    value: Formatters.sleepDuration(average),
                    detail: nil
                )
            }
            row(
                symbol: "checkmark.circle.fill",
                tint: Palette.sleep,
                title: String(localized: "Sleep goal met"),
                value: String(localized: "\(review.nightsAtSleepGoal) of \(review.nightsWithSleep)"),
                detail: String(localized: "nights")
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func row(
        symbol: String,
        tint: Color,
        title: String,
        value: String,
        detail: String?,
        chevron: Bool = false
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.15), in: Circle())
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(value)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                if let detail {
                    Text(detail)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .layoutPriority(1)
            if chevron {
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    // MARK: States

    private var loadingCard: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Reading a year of Health data…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Palette.accent)
            Text("No activity recorded in \(year.formatted(.number.grouping(.never))).")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("The Year in Review comes from steps, walks, jogs, runs and sleep in Apple Health.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func rangeText(_ review: YearInReview) -> String {
        let first = review.firstDay.formatted(.dateTime.day().month(.abbreviated))
        let last = review.lastDay.formatted(.dateTime.day().month(.abbreviated))
        return String(localized: "\(first) – \(last)")
    }

    private func weekdayName(_ weekday: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        return symbols.indices.contains(weekday - 1) ? symbols[weekday - 1] : ""
    }
}

private struct YearChoice: Hashable, Identifiable {
    let year: Int
    var id: Int { year }
}

/// Summary card in December and January opening the Year in Review.
struct YearInReviewBanner: View {
    @Environment(AppModel.self) private var model

    private var year: Int { YearInReview.defaultYear() }

    var body: some View {
        if YearInReview.isSeason(), model.settings.dismissedYearInReview != year,
           model.health.hasLoadedStats, !model.health.accessLikelyMissing {
            NavigationLink {
                YearInReviewView(year: year)
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "sparkles")
                        .font(.title2)
                        .foregroundStyle(Palette.accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your \(year.formatted(.number.grouping(.never))) in review")
                            .font(.headline)
                        Text("Steps, distance, best month and personal bests.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(16)
                .padding(.trailing, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
            .overlay(alignment: .topTrailing) {
                Button {
                    withAnimation { model.settings.dismissedYearInReview = year }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(10)
                }
                .accessibilityLabel("Close")
            }
        }
    }
}

extension ShareCards {
    /// The Year in Review: steps, distance, energy, active days, each kind's
    /// distance and the longest run.
    static func yearInReview(_ review: YearInReview, settings: AppSettings) -> ShareCardContent {
        let metric = settings.usesMetric
        var stats: [ShareCardContent.Stat] = [
            .init(
                label: String(localized: "Distance"),
                value: Formatters.distanceValue(review.distanceMeters, metric: metric),
                unit: Formatters.distanceUnit(review.distanceMeters, metric: metric)
            ),
            .init(label: String(localized: "Energy"), value: Formatters.calories(review.calories), unit: Formatters.energyUnit),
            .init(label: String(localized: "Active days"), value: review.activeDays.formatted(), unit: ""),
            .init(label: String(localized: "Step goal met"), value: review.daysAtStepGoal.formatted(), unit: String(localized: "days"))
        ]
        if review.bestStepStreak > 1 {
            stats.append(.init(
                label: String(localized: "Longest step streak"),
                value: review.bestStepStreak.formatted(),
                unit: String(localized: "days")
            ))
        }
        if let session = review.longestSession {
            stats.append(.init(
                label: session.kind == .run ? String(localized: "Longest run") : String(localized: "Longest jog"),
                value: Formatters.distanceValue(session.distanceMeters, metric: metric),
                unit: Formatters.distanceUnit(session.distanceMeters, metric: metric)
            ))
        }
        if let month = review.bestMonth {
            stats.append(.init(
                label: String(localized: "Best month"),
                value: month.month.formatted(.dateTime.month(.wide)),
                unit: ""
            ))
        }
        if let average = review.averageSleep {
            stats.append(.init(label: String(localized: "Average night"), value: Formatters.sleepDuration(average), unit: ""))
        }
        let lines = [ActivityKind.run, .jog, .walk].compactMap { kind -> String? in
            guard let total = review.byKind[kind], total.distanceMeters > 1 else { return nil }
            return "\(kind.title) · \(Formatters.distance(total.distanceMeters, metric: metric)) · \(String(localized: "Sessions: \(total.sessions)"))"
        }
        return ShareCardContent(
            title: String(localized: "Your \(review.year.formatted(.number.grouping(.never)))"),
            subtitle: String(localized: "Year in Review"),
            symbol: "sparkles",
            tint: Palette.accent,
            headline: .init(label: String(localized: "Steps"), value: Formatters.steps(review.steps), unit: String(localized: "steps")),
            stats: stats,
            lines: lines
        )
    }
}
