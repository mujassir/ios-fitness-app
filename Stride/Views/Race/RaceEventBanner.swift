import SwiftUI

/// A race's picture, cut to a rounded square like an app icon.
struct RaceIcon: View {
    let name: String
    var size: CGFloat = 44

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Top of Summary: the next organised race in this region, with a way to set
/// it up here and a link to register. Closing it hides that event for good;
/// it stays in Settings → Goals → Race.
struct RaceEventBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let event = RaceEvent.forBanner(dismissed: model.settings.dismissedRaceEvents) {
            card(event)
        }
    }

    private func card(_ event: RaceEvent) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                RaceIcon(name: event.icon, size: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.name)
                        .font(.headline)
                    Text(verbatim: "\(RaceEvent.text(event.date(), .dateTime.day().month(.wide))) · \(String(localized: "\(event.daysToGo()) days to go"))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.trailing, 20)
                Spacer(minLength: 0)
            }
            Text("Get a week-by-week plan, reminders and a preparation guide.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { buttons(event) }
                VStack(spacing: 10) { buttons(event) }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Button {
                withAnimation { model.settings.dismissedRaceEvents.append(event.id) }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
    }

    @ViewBuilder
    private func buttons(_ event: RaceEvent) -> some View {
        NavigationLink {
            RaceGoalView(event: event)
        } label: {
            Text("Set up my race")
                .foregroundStyle(Palette.onAccent)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        if let url = event.registrationURL {
            Link(destination: url) {
                Label("Register", systemImage: "arrow.up.forward")
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityHint("Opens the organiser's site in your browser")
        }
    }
}
