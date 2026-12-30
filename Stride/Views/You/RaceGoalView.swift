import SwiftUI

/// You → Goals → Race: the race being trained for. One at a time.
struct RaceGoalView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// Opens an empty form for the next race once the last one is over.
    var isNewRace = false

    @State private var name = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 84, to: .now) ?? .now
    @State private var distance: RaceGoal.Distance = .marathon
    @State private var customDistance: Double = 15
    @State private var hasGoalTime = false
    @State private var hours = 4
    @State private var minutes = 0
    @State private var seconds = 0
    @State private var loaded = false

    private var metric: Bool { model.settings.usesMetric }
    private var existing: RaceGoal? { isNewRace ? nil : model.settings.raceGoal }

    private var draft: RaceGoal {
        RaceGoal(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date,
            distance: distance,
            customMeters: distance == .custom ? customDistance * (metric ? 1000 : PersonalBests.mile) : nil,
            goalSeconds: hasGoalTime ? Double(hours * 3600 + minutes * 60 + seconds) : nil,
            createdAt: existing?.createdAt ?? .now
        )
    }

    private var canSave: Bool {
        draft.meters > 0 && (!hasGoalTime || (draft.goalSeconds ?? 0) > 0)
    }

    var body: some View {
        Form {
            Section {
                Picker("Distance", selection: $distance) {
                    ForEach(RaceGoal.Distance.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                if distance == .custom {
                    LabeledContent(metric ? String(localized: "Kilometers") : String(localized: "Miles")) {
                        TextField("Distance", value: $customDistance, format: .number.precision(.fractionLength(0...2)))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                DatePicker("Race day", selection: $date, in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date)
                TextField("Name (optional)", text: $name)
            }

            Section {
                Toggle("Goal time", isOn: $hasGoalTime.animation())
                if hasGoalTime {
                    TimeWheels(hours: $hours, minutes: $minutes, seconds: $seconds)
                    if let pace = draft.goalSecondsPerMeter {
                        LabeledContent("Goal pace", value: Formatters.pace(secondsPerMeter: pace, metric: metric))
                    }
                }
            } footer: {
                Text("RunCheck shows the days to go and your goal pace in the Running tab, and your running each week in its Week view. Your race stays on this iPhone.")
            }

            if existing != nil {
                Section {
                    Button("Remove Race", role: .destructive) {
                        model.settings.raceGoal = nil
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle(existing == nil ? String(localized: "Add a race") : String(localized: "Race"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    model.settings.raceGoal = draft
                    Task { await model.updateTrainingWeeks() }
                    dismiss()
                }
                .disabled(!canSave)
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let race = existing else { return }
        name = race.name
        date = race.date
        distance = race.distance
        if let custom = race.customMeters {
            customDistance = custom / (metric ? 1000 : PersonalBests.mile)
        }
        if let goal = race.goalSeconds {
            hasGoalTime = true
            let total = Int(goal)
            hours = total / 3600
            minutes = total % 3600 / 60
            seconds = total % 60
        }
    }
}

/// Hours, minutes and seconds wheels for a race time.
struct TimeWheels: View {
    @Binding var hours: Int
    @Binding var minutes: Int
    @Binding var seconds: Int

    var body: some View {
        HStack(spacing: 0) {
            wheel($hours, range: 0...9, unit: String(localized: "h", comment: "Goal time: hours"))
            wheel($minutes, range: 0...59, unit: String(localized: "min", comment: "Goal time: minutes"))
            wheel($seconds, range: 0...59, unit: String(localized: "s", comment: "Goal time: seconds"))
        }
        .frame(height: 140)
    }

    private func wheel(_ value: Binding<Int>, range: ClosedRange<Int>, unit: String) -> some View {
        Picker(unit, selection: value) {
            ForEach(Array(range), id: \.self) { number in
                Text("\(number) \(unit)").tag(number)
            }
        }
        .pickerStyle(.wheel)
        .frame(maxWidth: .infinity)
        .clipped()
    }
}

/// The Race row in You → Goals.
struct RaceGoalRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationLink {
            RaceGoalView()
        } label: {
            LabeledContent {
                if let race = model.settings.raceGoal, race.phase() != .expired {
                    Text("\(race.title(metric: model.settings.usesMetric)) · \(race.date.formatted(.dateTime.day().month(.abbreviated)))")
                } else {
                    Text("Add a race")
                }
            } label: {
                Label {
                    Text("Race")
                } icon: {
                    Image(systemName: "flag.checkered")
                        .foregroundStyle(ActivityKind.run.color)
                }
            }
        }
    }
}
