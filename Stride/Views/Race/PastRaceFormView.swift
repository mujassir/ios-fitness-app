import SwiftUI

/// Adds a race already run, or edits one: its name, day, distance and
/// official time. The rest comes from Health.
struct PastRaceFormView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// The race being edited, or nil to add one.
    let race: PastRace?

    @State private var name = ""
    @State private var date = Date.now
    @State private var distance: RaceGoal.Distance = .marathon
    @State private var customDistance: Double = 15
    @State private var hasOfficialTime = false
    @State private var hours = 4
    @State private var minutes = 0
    @State private var seconds = 0
    @State private var loaded = false
    @State private var confirmsDelete = false

    private var metric: Bool { model.settings.usesMetric }

    private var draft: PastRace {
        var draft = race ?? PastRace(date: date, distance: distance)
        draft.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.date = date
        draft.distance = distance
        draft.customMeters = distance == .custom ? customDistance * (metric ? 1000 : PersonalBests.mile) : nil
        draft.officialSeconds = hasOfficialTime ? Double(hours * 3600 + minutes * 60 + seconds) : nil
        return draft
    }

    private var canSave: Bool {
        draft.meters > 0 && (!hasOfficialTime || (draft.officialSeconds ?? 0) > 0)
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
                DatePicker("Race day", selection: $date, in: ...Date.now, displayedComponents: .date)
                TextField("Name (optional)", text: $name)
            }

            Section {
                Toggle("Official time", isOn: $hasOfficialTime.animation())
                if hasOfficialTime {
                    TimeWheels(hours: $hours, minutes: $minutes, seconds: $seconds)
                }
            } footer: {
                Text("RunCheck finds the race in Apple Health on this day. Add the organiser’s time to use it as your finish time.")
            }

            if race != nil {
                Section {
                    Button("Remove Race", role: .destructive) { confirmsDelete = true }
                }
            }
        }
        .navigationTitle(race == nil ? String(localized: "Add a past race") : String(localized: "Edit race"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    model.settings.savePastRace(draft)
                    dismiss()
                }
                .disabled(!canSave)
            }
        }
        .confirmationDialog("Remove this race?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Remove Race", role: .destructive) {
                dismiss()
                if let race { model.settings.deletePastRace(race) }
            }
        } message: {
            Text("Your Apple Health data isn’t changed.")
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let race else { return }
        name = race.name
        date = race.date
        distance = race.distance
        if let custom = race.customMeters {
            customDistance = custom / (metric ? 1000 : PersonalBests.mile)
        }
        // Without an official time yet, the wheels start at Health's.
        let time = race.officialSeconds ?? model.finishSeconds(for: race)
        if let time {
            let total = Int(time)
            hours = min(total / 3600, 9)
            minutes = total % 3600 / 60
            seconds = total % 60
        }
        hasOfficialTime = race.officialSeconds != nil
    }
}
