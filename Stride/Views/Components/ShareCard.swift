import SwiftUI
import UniformTypeIdentifiers

/// What a share card shows, as plain values. The image itself is only drawn
/// when the person picks where to send it, and nothing is stored.
struct ShareCardContent: Sendable {
    struct Stat: Sendable {
        var label: String
        var value: String
        var unit: String
    }

    /// Date or kind shown at the top, e.g. "Sunday, 22 November" or "Running".
    var title: String
    var subtitle: String?
    /// Kind icon for a session card.
    var symbol: String?
    var tint: Color
    /// Large figure for a session, e.g. "9.85" with unit "km".
    var headline: Stat?
    var rings: [SummaryRings.Ring] = []
    var stats: [Stat] = []
    /// One line per kind on a summary, e.g. "Running · 9.85 km · 1:01:00".
    var lines: [String] = []
}

extension SummaryRings.Ring: @unchecked Sendable {}

/// The card as a PNG for `ShareLink`. Rendering waits until the share sheet
/// asks for the data.
struct ShareCardImage: Transferable, Sendable {
    let content: ShareCardContent

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { card in
            guard let data = await card.renderPNG() else {
                throw CocoaError(.fileWriteUnknown)
            }
            return data
        }
        .suggestedFileName("RunCheck.png")
    }

    @MainActor
    func renderPNG() -> Data? {
        let renderer = ImageRenderer(content: ShareCardView(content: content))
        renderer.scale = 3
        return renderer.uiImage?.pngData()
    }
}

/// Share button that sends the card image only, with no text or link.
struct ShareCardButton: View {
    @Environment(AppModel.self) private var model
    let content: ShareCardContent
    var label: String = String(localized: "Share")

    var body: some View {
        ShareLink(
            item: ShareCardImage(content: content),
            preview: SharePreview(content.title, image: Image("BrandMark"))
        ) {
            Label(label, systemImage: "square.and.arrow.up")
        }
        .accessibilityLabel("Share \(content.title)")
        .simultaneousGesture(TapGesture().onEnded {
            model.noteStatsShared()
        })
    }
}

// MARK: - Card

struct ShareCardView: View {
    let content: ShareCardContent

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            brand

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    if let symbol = content.symbol {
                        Image(systemName: symbol)
                            .foregroundStyle(content.tint)
                    }
                    Text(content.title)
                }
                .font(.title2.bold())
                if let subtitle = content.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let headline = content.headline {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(headline.value)
                        .font(.system(size: 56, weight: .bold, design: .rounded).monospacedDigit())
                    Text(headline.unit)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(content.tint)
            }

            if !content.rings.isEmpty {
                rings
            }

            if !content.stats.isEmpty {
                statGrid
            }

            if !content.lines.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(content.lines, id: \.self) { line in
                        Text(line)
                            .font(.subheadline.weight(.medium).monospacedDigit())
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 360, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(white: 0.13), Color(white: 0.06)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
    }

    private var brand: some View {
        HStack(spacing: 8) {
            Image("BrandMark")
                .resizable()
                .frame(width: 26, height: 26)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            Text("RunCheck")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    private var rings: some View {
        HStack(spacing: 18) {
            ConcentricRings(rings: content.rings)
                .frame(width: 160, height: 160)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(content.rings) { ring in
                    HStack(spacing: 8) {
                        Image(systemName: ring.symbol)
                            .foregroundStyle(ring.color)
                            .frame(width: 18)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(ring.title)
                                .font(.caption.weight(.semibold))
                            Text(ring.detail)
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                }
            }
        }
    }

    private var statGrid: some View {
        Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 14) {
            ForEach(Array(stride(from: 0, to: content.stats.count, by: 2)), id: \.self) { index in
                GridRow {
                    statCell(content.stats[index])
                    if index + 1 < content.stats.count {
                        statCell(content.stats[index + 1])
                    }
                }
            }
        }
    }

    private func statCell(_ stat: ShareCardContent.Stat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(stat.label.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(stat.value)
                    .font(.title3.bold().monospacedDigit())
                if !stat.unit.isEmpty {
                    Text(stat.unit)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Builders

@MainActor
enum ShareCards {
    /// Summary for a day, week or month: rings, totals and each kind's sessions.
    static func summary(
        caption: String,
        breakdown: ActivityStatsBreakdown,
        goalPeriod: GoalPeriod,
        settings: AppSettings
    ) -> ShareCardContent {
        let metric = settings.usesMetric
        let totals = breakdown.totals
        let distance = (
            Formatters.distanceValue(totals.distanceMeters, metric: metric),
            Formatters.distanceUnit(totals.distanceMeters, metric: metric)
        )
        var stats = [
            ShareCardContent.Stat(label: String(localized: "Distance"), value: distance.0, unit: distance.1),
            ShareCardContent.Stat(label: String(localized: "Steps"), value: Formatters.steps(totals.steps), unit: String(localized: "")),
            ShareCardContent.Stat(label: String(localized: "Energy"), value: Formatters.calories(totals.calories), unit: Formatters.energyUnit)
        ]
        if totals.duration >= 60 {
            stats.append(.init(label: String(localized: "Time"), value: Formatters.duration(totals.duration), unit: String(localized: "")))
        }

        let rings = SummaryRings.shownTabs(settings)
            .map { SummaryRings.ring(for: $0, settings: settings, breakdown: breakdown, goalPeriod: goalPeriod) }
            .filter(\.hasValue)

        let lines = ActivityKind.allCases.compactMap { kind -> String? in
            let stats = breakdown.byKind[kind] ?? ActivityKindStats()
            guard stats.count > 0 else { return nil }
            let sessions = stats.count > 1 ? " (" + String(localized: "\(stats.count) sessions") + ")" : ""
            return "\(kind.title) · \(Formatters.distance(stats.distanceMeters, metric: metric)) · \(Formatters.duration(stats.duration))\(sessions)"
        }


        return ShareCardContent(
            title: caption,
            subtitle: nil,
            symbol: nil,
            tint: Palette.steps,
            headline: nil,
            rings: rings,
            stats: stats,
            lines: lines
        )
    }

    /// One walk, jog or run: distance, time, speed, pace and energy.
    static func session(_ session: HealthActivitySession, metric: Bool) -> ShareCardContent {
        let day = session.start.formatted(.dateTime.weekday(.wide).day().month(.wide))
        let times = "\(session.start.formatted(date: .omitted, time: .shortened)) – \(session.end.formatted(date: .omitted, time: .shortened))"
        let distanceValue = Formatters.distanceValue(session.distanceMeters, metric: metric)
        let distanceUnit = Formatters.distanceUnit(session.distanceMeters, metric: metric)

        var stats = [
            ShareCardContent.Stat(label: String(localized: "Time"), value: Formatters.duration(session.duration), unit: String(localized: "")),
            ShareCardContent.Stat(
                label: String(localized: "Avg speed"),
                value: Formatters.speedValue(session.averageSpeedKmh, metric: metric),
                unit: Formatters.speedUnit(metric: metric)
            ),
            ShareCardContent.Stat(
                label: String(localized: "Pace"),
                value: Formatters.paceValue(secondsPerMeter: session.averagePaceSecondsPerMeter, metric: metric),
                unit: Formatters.paceUnit(metric: metric)
            ),
            ShareCardContent.Stat(label: String(localized: "Energy"), value: Formatters.calories(session.calories), unit: Formatters.energyUnit)
        ]
        if session.steps > 0 {
            stats.append(.init(label: String(localized: "Steps"), value: Formatters.steps(session.steps), unit: String(localized: "")))
        }


        return ShareCardContent(
            title: session.kind.title,
            subtitle: "\(day) · \(times)",
            symbol: session.kind.symbol,
            tint: session.kind.color,
            headline: .init(label: String(localized: "Distance"), value: distanceValue, unit: distanceUnit),
            stats: stats
        )
    }
}

// MARK: - Tab cards

extension ShareCards {
    /// Running, Jogging or Walk tab: totals plus detail from the sessions
    /// (speed, pace, cadence, longest), and each session as a line.
    static func kind(
        _ kind: ActivityKind,
        caption: String,
        breakdown: ActivityStatsBreakdown,
        settings: AppSettings
    ) -> ShareCardContent {
        let metric = settings.usesMetric
        let stats = breakdown.byKind[kind] ?? ActivityKindStats()
        let sessions = breakdown.sessions.filter { $0.kind == kind }.sorted { $0.start < $1.start }
        let speedUnit = Formatters.speedUnit(metric: metric)
        let paceUnit = Formatters.paceUnit(metric: metric)

        var items: [ShareCardContent.Stat] = [
            .init(label: String(localized: "Time"), value: Formatters.duration(stats.duration), unit: String(localized: "")),
            .init(
                label: String(localized: "Avg speed"),
                value: Formatters.speedValue(stats.duration > 0 ? stats.distanceMeters / stats.duration * 3.6 : nil, metric: metric),
                unit: speedUnit
            ),
            .init(
                label: String(localized: "Avg pace"),
                value: Formatters.paceValue(secondsPerMeter: stats.averagePaceSecondsPerMeter, metric: metric),
                unit: paceUnit
            ),
            .init(label: String(localized: "Energy"), value: Formatters.calories(stats.calories), unit: Formatters.energyUnit),
            .init(label: String(localized: "Steps"), value: Formatters.steps(stats.steps), unit: String(localized: ""))
        ]
        if !sessions.isEmpty {
            items.append(.init(label: String(localized: "Sessions"), value: String(localized: "\(sessions.count)"), unit: String(localized: "")))
        }
        if let top = sessions.compactMap(\.maxSpeedKmh).max() {
            items.append(.init(label: String(localized: "Top speed"), value: Formatters.speedValue(top, metric: metric), unit: speedUnit))
        }
        if let best = sessions.compactMap(\.minPaceSecondsPerMeter).min() {
            items.append(.init(label: String(localized: "Best pace"), value: Formatters.paceValue(secondsPerMeter: best, metric: metric), unit: paceUnit))
        }
        if let cadence = weightedCadence(sessions) {
            items.append(.init(label: String(localized: "Cadence"), value: Formatters.tempoValue(cadence), unit: Formatters.tempoUnit))
        }
        if sessions.count > 1, let longest = sessions.max(by: { $0.distanceMeters < $1.distanceMeters }) {
            items.append(.init(
                label: String(localized: "Longest"),
                value: Formatters.distanceValue(longest.distanceMeters, metric: metric),
                unit: Formatters.distanceUnit(longest.distanceMeters, metric: metric)
            ))
        }

        // One line per session: when, distance, time and pace.
        let multiDay = Set(sessions.map { Calendar.current.startOfDay(for: $0.start) }).count > 1
        var lines = sessions.suffix(8).map { session -> String in
            let when = multiDay
                ? session.start.formatted(.dateTime.weekday(.abbreviated).day())
                : session.start.formatted(date: .omitted, time: .shortened)
            let pace = Formatters.pace(secondsPerMeter: session.averagePaceSecondsPerMeter, metric: metric)
            return "\(when) · \(Formatters.distance(session.distanceMeters, metric: metric)) · \(Formatters.duration(session.duration)) · \(pace)"
        }
        if sessions.count > 8 {
            lines.insert(String(localized: "… and \(sessions.count - 8) earlier"), at: 0)
        }

        return ShareCardContent(
            title: caption,
            subtitle: kind.title,
            symbol: kind.symbol,
            tint: kind.color,
            headline: .init(
                label: String(localized: "Distance"),
                value: Formatters.distanceValue(stats.distanceMeters, metric: metric),
                unit: Formatters.distanceUnit(stats.distanceMeters, metric: metric)
            ),
            stats: items,
            lines: lines
        )
    }

    /// Steps tab: steps with distance, energy, time and, over several days,
    /// the daily average, best day and each day's steps.
    static func steps(
        caption: String,
        breakdown: ActivityStatsBreakdown,
        days: [Date],
        daySummary: (Date) -> HealthDaySummary,
        settings: AppSettings
    ) -> ShareCardContent {
        let metric = settings.usesMetric
        let totals = breakdown.totals
        var items: [ShareCardContent.Stat] = [
            .init(
                label: String(localized: "Distance"),
                value: Formatters.distanceValue(totals.distanceMeters, metric: metric),
                unit: Formatters.distanceUnit(totals.distanceMeters, metric: metric)
            ),
            .init(label: String(localized: "Energy"), value: Formatters.calories(totals.calories), unit: Formatters.energyUnit),
            .init(label: String(localized: "Active time"), value: Formatters.duration(totals.duration), unit: String(localized: ""))
        ]
        let perDay = days.map { ($0, daySummary($0).steps) }
        if perDay.count > 1 {
            let average = perDay.reduce(0) { $0 + $1.1 } / perDay.count
            items.append(.init(label: String(localized: "Daily avg"), value: Formatters.steps(average), unit: String(localized: "")))
            if let best = perDay.max(by: { $0.1 < $1.1 }), best.1 > 0 {
                items.append(.init(
                    label: String(localized: "Best day"),
                    value: Formatters.steps(best.1),
                    unit: best.0.formatted(.dateTime.weekday(.abbreviated).day())
                ))
            }
        }
        return ShareCardContent(
            title: caption,
            subtitle: String(localized: "Steps"),
            symbol: ActivityTab.stepper.symbol,
            tint: Palette.steps,
            headline: .init(label: String(localized: "Steps"), value: Formatters.steps(totals.steps), unit: String(localized: "steps")),
            stats: items,
            lines: dayLines(perDay.map { ($0.0, Formatters.steps($0.1)) })
        )
    }

    /// Energy tab: active energy with time, steps, energy by kind and, over
    /// several days, the daily average, best day and each day's energy.
    static func energy(
        caption: String,
        breakdown: ActivityStatsBreakdown,
        days: [Date],
        daySummary: (Date) -> HealthDaySummary
    ) -> ShareCardContent {
        let totals = breakdown.totals
        var items: [ShareCardContent.Stat] = [
            .init(label: String(localized: "Time"), value: Formatters.duration(totals.duration), unit: ""),
            .init(label: String(localized: "Steps"), value: Formatters.steps(totals.steps), unit: String(localized: ""))
        ]
        for kind in ActivityKind.allCases {
            if let stats = breakdown.byKind[kind], stats.calories > 1 {
                items.append(.init(label: kind.title, value: Formatters.calories(stats.calories), unit: Formatters.energyUnit))
            }
        }
        let perDay = days.map { ($0, daySummary($0).calories) }
        if perDay.count > 1 {
            let average = perDay.reduce(0) { $0 + $1.1 } / Double(perDay.count)
            items.append(.init(label: String(localized: "Daily avg"), value: Formatters.calories(average), unit: Formatters.energyUnit))
            if let best = perDay.max(by: { $0.1 < $1.1 }), best.1 > 0.5 {
                items.append(.init(
                    label: String(localized: "Best day"),
                    value: Formatters.calories(best.1),
                    unit: best.0.formatted(.dateTime.weekday(.abbreviated).day())
                ))
            }
        }
        return ShareCardContent(
            title: caption,
            subtitle: String(localized: "Energy"),
            symbol: ActivityTab.energy.symbol,
            tint: Palette.energy,
            headline: .init(label: String(localized: "Energy"), value: Formatters.calories(totals.calories), unit: Formatters.energyUnit),
            stats: items,
            lines: dayLines(perDay.map { ($0.0, Formatters.calories($0.1) + " " + Formatters.energyUnit) })
        )
    }

    /// Each day of a week as a line ("Mon 23 · 6,092"). Left out for a
    /// single day, and for a month where the list would be too long.
    private static func dayLines(_ values: [(Date, String)]) -> [String] {
        guard values.count > 1, values.count <= 7 else { return [] }
        return values.map { "\($0.0.formatted(.dateTime.weekday(.abbreviated).day())) · \($0.1)" }
    }

    /// Steps per minute across sessions, weighted by how long each lasted.
    private static func weightedCadence(_ sessions: [HealthActivitySession]) -> Double? {
        let pairs = sessions.compactMap { session in session.averageTempo.map { ($0, session.duration) } }
        let time = pairs.reduce(0) { $0 + $1.1 }
        guard time > 0 else { return nil }
        return pairs.reduce(0) { $0 + $1.0 * $1.1 } / time
    }
}

/// The date line at the top of each stats tab, with a Share button when
/// there's something to share.
struct CaptionShareRow: View {
    let caption: String
    let content: ShareCardContent?

    var body: some View {
        HStack {
            Text(caption)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let content {
                ShareCardButton(content: content)
                    .font(.subheadline.weight(.semibold))
            }
        }
    }
}
