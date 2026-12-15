import SwiftUI

/// Every personal best, grouped by speed, distance, and days and weeks
/// (issue #35). Opened from You.
struct PersonalBestsView: View {
    @Environment(AppModel.self) private var model

    private var metric: Bool { model.settings.usesMetric }
    private var bests: PersonalBests { model.settings.personalBests }

    var body: some View {
        List {
            if bests.isEmpty {
                Section {
                    if model.isScanningBests {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("Reading a year of Health data…")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("No personal bests yet. They appear here once Apple Health has walks, jogs or runs.")
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                group(String(localized: "Speed"), [metric ? .fastestKm : .fastestMile, .fastest5K, .fastest10K, .fastestHalfMarathon, .fastestMarathon])
                predictions
                group(String(localized: "Distance"), [.longestRun, .longestJog, .longestWalk])
                group(String(localized: "Days and weeks"), [.mostStepsDay, .mostStepsWeek, .mostDistanceDay])
                Section {
                } footer: {
                    Text("From your sessions and daily totals in Apple Health over the last year. Records stay on this iPhone, so older ones are kept. Fastest times come from runs and jogs.")
                }
            }
        }
        .navigationTitle(String(localized: "Personal bests"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .clearsTabBar()
        .refreshable { await model.updatePersonalBests(force: true) }
        .task { await model.updatePersonalBests() }
        .overlay(alignment: .top) {
            if model.isScanningBests, !bests.isEmpty {
                ProgressView()
                    .padding(8)
            }
        }
    }

    /// Estimated race times from the last 8 weeks.
    @ViewBuilder
    private var predictions: some View {
        let predictions = model.racePredictions
        if !predictions.isEmpty {
            Section {
                ForEach(predictions) { prediction in
                    RacePredictionRow(prediction: prediction, metric: metric)
                }
            } header: {
                Text("Estimated race times")
            } footer: {
                if predictions.contains(where: { $0.distance == .marathon }) {
                    Text("From your best 5 km or longer in the last 8 weeks. Estimates assume you train for the distance.")
                } else {
                    Text("From your best 5 km or longer in the last 8 weeks. Estimates assume you train for the distance. Run 10 km or more to see a marathon estimate.")
                }
            }
        }
    }

    @ViewBuilder
    private func group(_ title: String, _ kinds: [PersonalBestKind]) -> some View {
        let records = kinds.compactMap { bests[$0] }
        if !records.isEmpty {
            Section(title) {
                ForEach(records) { record in
                    PersonalBestRow(record: record, metric: metric)
                }
            }
        }
    }
}

struct PersonalBestRow: View {
    let record: PersonalBest
    let metric: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: record.kind.symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(record.activity?.color ?? Palette.steps)
                .frame(width: 32, height: 32)
                .background((record.activity?.color ?? Palette.steps).opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(record.kind.title)
                    .font(.subheadline.weight(.semibold))
                Text(PersonalBestFormat.date(record))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(PersonalBestFormat.value(record, metric: metric))
                    .font(.headline.monospacedDigit())
                if let detail = PersonalBestFormat.detail(record, metric: metric) {
                    Text(detail)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct RacePredictionRow: View {
    let prediction: RacePrediction
    let metric: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "flag.checkered")
                .font(.body.weight(.semibold))
                .foregroundStyle(ActivityKind.run.color)
                .frame(width: 32, height: 32)
                .background(ActivityKind.run.color.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(prediction.distance.title)
                    .font(.subheadline.weight(.semibold))
                Text("From your best \(prediction.sourceDistance.inSentence) on \(prediction.sourceDate.formatted(.dateTime.day().month(.abbreviated)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(Formatters.duration(prediction.seconds))
                    .font(.headline.monospacedDigit())
                if let meters = prediction.distance.meters {
                    Text(Formatters.pace(secondsPerMeter: prediction.seconds / meters, metric: metric))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

enum PersonalBestFormat {
    static func value(_ record: PersonalBest, metric: Bool) -> String {
        switch record.kind {
        case .fastestKm, .fastestMile, .fastest5K, .fastest10K, .fastestHalfMarathon, .fastestMarathon:
            Formatters.duration(record.value)
        case .longestRun, .longestJog, .longestWalk, .mostDistanceDay:
            Formatters.distance(record.value, metric: metric)
        case .mostStepsDay, .mostStepsWeek:
            String(localized: "\(Formatters.steps(Int(record.value))) steps")
        }
    }

    /// The pace of a fastest 5 km to marathon (for a km or a mile it's the time).
    static func detail(_ record: PersonalBest, metric: Bool) -> String? {
        guard record.kind != .fastestKm, record.kind != .fastestMile,
              let meters = record.kind.distanceMeters, record.value > 0 else { return nil }
        return Formatters.pace(secondsPerMeter: record.value / meters, metric: metric)
    }

    static func date(_ record: PersonalBest) -> String {
        let day = record.date.formatted(.dateTime.day().month(.abbreviated).year())
        switch record.kind {
        case .mostStepsWeek: return String(localized: "Week of \(day)")
        default: return day
        }
    }
}

/// Shown on a session that set a personal best.
struct PersonalBestBadge: View {
    let records: [PersonalBest]

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "trophy.fill")
                .font(.title2)
                .foregroundStyle(.yellow)
            VStack(alignment: .leading, spacing: 4) {
                Text("Personal best")
                    .font(.headline)
                Text(records.map(\.kind.title).formatted(.list(type: .and)))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
