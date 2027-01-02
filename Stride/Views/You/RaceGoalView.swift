import SwiftUI

/// Settings → Goals → Race: the race being trained for. One at a time.
struct RaceGoalView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// Opens an empty form for the next race once the last one is over.
    private let isNewRace: Bool

    @State private var name = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 84, to: .now) ?? .now
    @State private var distance: RaceGoal.Distance = .marathon
    @State private var customDistance: Double = 15
    @State private var hasGoalTime = false
    @State private var hours = 4
    @State private var minutes = 0
    @State private var seconds = 0
    @State private var loaded = false
    /// The organised event picked, which sets the date and the distances.
    @State private var event: RaceEvent?
    @State private var hasPlan = true
    @State private var runDays: Set<Int> = []
    @State private var longRunDay = 7
    /// Recent running has been read, so a new plan starts from the right place.
    @State private var historyReady = false
    @State private var remindersOn = false
    @State private var reminders = RaceReminderSettings()
    @State private var notificationsDenied = false

    /// Opens with an event filled in, from its banner.
    init(event: RaceEvent? = nil, isNewRace: Bool = false) {
        self.isNewRace = isNewRace
        _event = State(initialValue: event)
    }

    private var metric: Bool { model.settings.usesMetric }
    private var existing: RaceGoal? { isNewRace ? nil : model.settings.activeRace }

    private var draft: RaceGoal {
        // From the saved race, so registration and ticked tips are kept.
        var race = existing ?? RaceGoal(date: date, distance: distance)
        race.eventID = event?.id
        race.name = event == nil ? name.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        race.date = event?.date() ?? date
        race.distance = distance
        race.customMeters = distance == .custom ? customDistance * (metric ? 1000 : PersonalBests.mile) : nil
        race.goalSeconds = hasGoalTime ? Double(hours * 3600 + minutes * 60 + seconds) : nil
        race.plan = hasPlan ? draftPlan : nil
        race.reminders = remindersOn && reminders.isAnyOn ? reminders : nil
        return race
    }

    /// A plan already going keeps its starting point; only the days change.
    private var draftPlan: TrainingPlan {
        let days = runDays.union([longRunDay]).sorted()
        if var plan = existing?.plan {
            plan.runDays = days
            plan.longRunDay = longRunDay
            return plan
        }
        return .starting(from: model.trainingWeeks, runDays: days, longRunDay: longRunDay)
    }

    private var canSave: Bool {
        draft.meters > 0
            && (!hasGoalTime || (draft.goalSeconds ?? 0) > 0)
            && (!hasPlan || existing?.plan != nil || historyReady)
    }

    private var distances: [RaceGoal.Distance] {
        event?.options.map(\.distance) ?? RaceGoal.Distance.allCases
    }

    /// Events to pick from while adding a race.
    private var events: [RaceEvent] {
        existing == nil && event == nil ? RaceEvent.upcoming() : []
    }

    var body: some View {
        Form {
            if !events.isEmpty {
                Section("Find a race") {
                    ForEach(events) { event in
                        Button { pick(event) } label: { eventRow(event) }
                            .buttonStyle(.plain)
                    }
                }
            }
            if let event {
                Section {
                    eventRow(event)
                    if let url = event.registrationURL {
                        Link(destination: url) {
                            Label("Register with the organiser", systemImage: "arrow.up.forward")
                        }
                    }
                    Button("Enter a different race") {
                        date = event.date()
                        self.event = nil
                    }
                } footer: {
                    RaceEventNote()
                }
            }

            Section {
                Picker("Distance", selection: $distance) {
                    ForEach(distances) { option in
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
                if event == nil {
                    DatePicker("Race day", selection: $date, in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date)
                    TextField("Name (optional)", text: $name)
                }
            } footer: {
                if let age = event?.option(for: distance)?.minimumAge {
                    Text("The organiser's minimum age for this distance is \(age).")
                }
            }

            planSection
            remindersSection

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
                        model.saveRace(nil)
                        dismiss()
                    }
                }
            }
        }
        .clearsTabBar()
        .navigationTitle(existing == nil ? String(localized: "Add a race") : String(localized: "Race"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    model.saveRace(draft)
                    Task { await model.updateTrainingWeeks() }
                    dismiss()
                }
                .disabled(!canSave)
            }
        }
        .onAppear(perform: load)
        .task {
            if model.trainingWeeks.isEmpty { await model.updateTrainingWeeks() }
            // Leaving the screen cancels the read: that isn't an empty history.
            guard !Task.isCancelled else { return }
            historyReady = true
        }
        .onChange(of: remindersOn) { _, isOn in
            guard isOn else { return }
            Task {
                guard await !RaceReminders.requestPermission() else { return }
                notificationsDenied = await RaceReminders.isDenied()
                remindersOn = false
            }
        }
    }

    // MARK: Event

    private func eventRow(_ event: RaceEvent) -> some View {
        HStack(spacing: 12) {
            RaceIcon(name: event.icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.name)
                    .font(.headline)
                Text("\(String(localized: event.city)) · \(RaceEvent.text(event.date(), .dateTime.day().month(.wide).year()))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func pick(_ picked: RaceEvent) {
        withAnimation { event = picked }
        if picked.option(for: distance) == nil, let first = picked.options.first {
            distance = first.distance
        }
    }

    // MARK: Plan

    @ViewBuilder
    private var planSection: some View {
        let race = draft
        Section {
            Toggle("Training plan", isOn: $hasPlan.animation())
            if hasPlan {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Running days")
                    HStack(spacing: 6) {
                        ForEach(weekdays, id: \.self) { dayButton($0) }
                    }
                }
                Picker("Long run day", selection: Binding(
                    get: { longRunDay },
                    set: { day in
                        // The long run moves; the number of days stays the same.
                        runDays.remove(longRunDay)
                        runDays.insert(day)
                        longRunDay = day
                    }
                )) {
                    ForEach(weekdays, id: \.self) { day in
                        Text(Calendar.current.standaloneWeekdaySymbols[day - 1]).tag(day)
                    }
                }
            }
        } footer: {
            if hasPlan, race.meters > 0, historyReady || existing?.plan != nil, let plan = race.plan {
                if plan.isEnoughTime(raceDate: race.date, raceMeters: race.meters) {
                    Text("Your plan starts from your last 4 weeks of running and jogging, and builds up gradually to race day.")
                } else if let suggestion = plan.suggestedDistance(from: distances, raceDate: race.date),
                          (suggestion.meters ?? 0) < race.meters {
                    Text("From your recent running, there isn't much time to get ready for this distance. Consider the \(suggestion.inSentence).")
                } else {
                    Text("From your recent running, there isn't much time to get ready for this distance. Take it easy and walk when you need to.")
                }
            }
        }
    }

    /// The week in the region's order.
    private var weekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    private func dayButton(_ day: Int) -> some View {
        let isOn = runDays.contains(day) || day == longRunDay
        return Button {
            // The long run's day always stays on.
            guard day != longRunDay else { return }
            if isOn { runDays.remove(day) } else { runDays.insert(day) }
        } label: {
            Text(Calendar.current.veryShortStandaloneWeekdaySymbols[day - 1])
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(isOn ? ActivityKind.run.color : Color.secondary.opacity(0.15), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Calendar.current.standaloneWeekdaySymbols[day - 1])
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Reminders

    private var remindersSection: some View {
        Section {
            Toggle("Reminders", isOn: $remindersOn.animation())
            if remindersOn {
                if hasPlan {
                    Toggle("Running days", isOn: $reminders.trainingDays)
                    if reminders.trainingDays {
                        DatePicker("Time", selection: time($reminders.trainingMinutes), displayedComponents: .hourAndMinute)
                    }
                    Toggle("New stages", isOn: $reminders.stages)
                }
                Toggle("Day before and race morning", isOn: $reminders.raceDay)
                if reminders.raceDay {
                    DatePicker("Race morning", selection: time($reminders.raceMorningMinutes), displayedComponents: .hourAndMinute)
                }
            }
            if notificationsDenied {
                Button("Turn on notifications in Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        } footer: {
            if notificationsDenied {
                Text("Notifications are off for RunCheck.")
            }
        }
    }

    /// Minutes after midnight, as the date a time picker edits.
    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60, second: 0, of: .now
                ) ?? .now
            },
            set: {
                let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
                minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        longRunDay = TrainingPlan.defaultLongRunDay()
        runDays = Set(TrainingPlan.defaultRunDays(longRunDay: longRunDay))
        guard let race = existing else { return }
        event = race.event
        hasPlan = race.plan != nil
        if let plan = race.plan {
            runDays = Set(plan.runDays)
            longRunDay = plan.longRunDay
        }
        if let saved = race.reminders {
            reminders = saved
            remindersOn = true
        }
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

/// The race's screen, or the form to add one. Decided once on opening, so
/// saving a new race goes back instead of swapping the screen underneath.
private struct RaceEntryView: View {
    @State private var hasRace = AppModel.shared.settings.activeRace != nil

    var body: some View {
        if hasRace { RaceDetailView() } else { RaceGoalView() }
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

/// The Race row in Settings → Goals, shown while the Race tab is on.
struct RaceGoalRow: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationLink {
            RaceEntryView()
        } label: {
            LabeledContent {
                if let race = model.settings.raceGoal, race.phase() != .expired {
                    Text("\(race.title(metric: model.settings.usesMetric)) · \(race.text(race.date, .dateTime.day().month(.abbreviated)))")
                } else {
                    Text("Add a race")
                }
            } label: {
                Label {
                    Text("Race")
                } icon: {
                    Image(systemName: ActivityTab.race.symbol)
                        .foregroundStyle(ActivityTab.race.color)
                }
            }
        }
    }
}
