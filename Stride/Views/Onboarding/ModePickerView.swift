import SwiftUI

/// First-launch tab chooser. Defaults to Steps; requires at least one tab.
struct ModePickerView: View {
    @Environment(AppModel.self) private var model
    @State private var selected: Set<ActivityTab> = ActivityTab.defaultEnabled

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            Text("Choose your tabs")
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Text("Pick the modes you care about. You can change these any time in Settings → Tabs.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
                .padding(.top, 8)

            // Seven tabs don't fit on a smaller iPhone, so the list scrolls.
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(ActivityTab.allCases) { tab in
                        Button {
                            toggle(tab)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: tab.symbol)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(tab.color)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tab.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(subtitle(for: tab))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: selected.contains(tab) ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundStyle(selected.contains(tab) ? tab.color : Color.secondary.opacity(0.35))
                            }
                            .padding(16)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected.contains(tab) ? [.isSelected] : [])
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button {
                model.finishModePicker(selected)
            } label: {
                Text("Continue")
                    .font(.headline)
                    .foregroundStyle(Palette.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
            .disabled(selected.isEmpty)
        }
        .background(Color(.systemBackground))
        .onAppear {
            // First-launch picker always starts from the new-install default (Steps).
            selected = ActivityTab.defaultEnabled
        }
    }

    private func toggle(_ tab: ActivityTab) {
        if selected.contains(tab) {
            guard selected.count > 1 else { return }
            selected.remove(tab)
        } else {
            selected.insert(tab)
        }
    }

    private func subtitle(for tab: ActivityTab) -> String {
        switch tab {
        case .run: String(localized: "Distance, pace and run sessions")
        case .jog: String(localized: "Easy-pace runs, tracked separately")
        case .walk: String(localized: "Steady walks that count as sessions")
        case .stepper: String(localized: "Daily, weekly and monthly step goals")
        case .energy: String(localized: "Active energy against your kcal goal")
        case .sleep: String(localized: "Time asleep, sleep stages and bedtimes")
        case .race: String(localized: "Your next race, past results and tips")
        }
    }
}
