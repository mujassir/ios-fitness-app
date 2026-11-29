import SwiftUI
import UIKit

/// Party-pop overlay shown once per achieved goal (tab × period × calendar anchor).
/// Production: only the **current** day / week / month, after a short delay.
/// TEMPORARY Debug: `DebugFlags.debugCelebratePastPeriods` also allows past periods.
struct GoalCelebrationModifier: ViewModifier {
    @Environment(AppModel.self) private var model
    let tabs: [ActivityTab]
    let breakdown: ActivityStatsBreakdown
    let goalPeriod: GoalPeriod
    let periodAnchor: Date
    /// False when the user is browsing an earlier day, week, or month.
    let isCurrentPeriod: Bool

    @State private var pendingTitles: [String] = []
    @State private var showOverlay = false
    @State private var particles: [CelebrationParticle] = []
    @State private var pendingTask: Task<Void, Never>?

    private static let appearDelay: Duration = .seconds(1)

    /// Production path requires current period; Debug may override via `debugCelebratePastPeriods`.
    private var allowsCelebration: Bool {
        isCurrentPeriod || DebugFlags.debugCelebratePastPeriods
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                if showOverlay {
                    ZStack {
                        Color.black.opacity(0.18)
                            .ignoresSafeArea()
                            .onTapGesture { dismiss() }

                        ForEach(particles) { particle in
                            Text(particle.emoji)
                                .font(.system(size: particle.size))
                                .position(particle.position)
                                .opacity(particle.opacity)
                        }

                        VStack(spacing: 12) {
                            Text("Goal reached!")
                                .font(.title.bold())
                            Text(pendingTitles.joined(separator: " · "))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Nice") { dismiss() }
                                .buttonStyle(.borderedProminent)
                                .padding(.top, 4)
                        }
                        .padding(28)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .padding(.horizontal, 32)
                        .transition(.scale.combined(with: .opacity))
                    }
                    .allowsHitTesting(true)
                }
            }
            .onAppear { scheduleEvaluate() }
            .onChange(of: celebrationToken) { _, _ in scheduleEvaluate() }
            .onDisappear { cancelPending() }
            .sensoryFeedback(.success, trigger: showOverlay)
    }

    private var celebrationToken: String {
        tabs.map(\.rawValue).joined(separator: ",")
            + "|\(goalPeriod.rawValue)|\(periodAnchor.timeIntervalSince1970)"
            + "|\(allowsCelebration)|\(Int(breakdown.totals.steps))"
    }

    private func scheduleEvaluate() {
        cancelPending()
        guard allowsCelebration, !showOverlay else { return }
        pendingTask = Task { @MainActor in
            try? await Task.sleep(for: Self.appearDelay)
            guard !Task.isCancelled else { return }
            evaluate()
        }
    }

    private func cancelPending() {
        pendingTask?.cancel()
        pendingTask = nil
    }

    private func evaluate() {
        guard allowsCelebration, !showOverlay else { return }
        var newly: [String] = []
        var keys: [String] = []
        for tab in tabs {
            let ring = SummaryRings.ring(
                for: tab,
                settings: model.settings,
                breakdown: breakdown,
                goalPeriod: goalPeriod
            )
            guard ring.progress >= 1 else { continue }
            let key = AppSettings.celebrationKey(tab: tab, period: goalPeriod, anchor: periodAnchor)
            guard !model.settings.hasCelebrated(key) else { continue }
            newly.append(tab.title)
            keys.append(key)
        }
        guard !newly.isEmpty else { return }
        for key in keys {
            model.settings.markCelebrated(key)
        }
        pendingTitles = newly
        spawnParticles()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            showOverlay = true
        }
    }

    private func dismiss() {
        withAnimation(.easeOut(duration: 0.2)) {
            showOverlay = false
            particles = []
            pendingTitles = []
        }
    }

    private func spawnParticles() {
        let emojis = ["🎉", "✨", "🎊", "⭐️", "🥳"]
        let bounds = UIScreen.main.bounds
        particles = (0..<28).map { index in
            CelebrationParticle(
                id: index,
                emoji: emojis[index % emojis.count],
                position: CGPoint(
                    x: CGFloat.random(in: 24...(bounds.width - 24)),
                    y: CGFloat.random(in: 80...(bounds.height * 0.55))
                ),
                size: CGFloat.random(in: 18...34),
                opacity: Double.random(in: 0.65...1)
            )
        }
    }
}

private struct CelebrationParticle: Identifiable {
    let id: Int
    let emoji: String
    var position: CGPoint
    var size: CGFloat
    var opacity: Double
}

extension View {
    func celebrateGoals(
        tabs: [ActivityTab],
        breakdown: ActivityStatsBreakdown,
        goalPeriod: GoalPeriod,
        periodAnchor: Date,
        isCurrentPeriod: Bool
    ) -> some View {
        modifier(
            GoalCelebrationModifier(
                tabs: tabs,
                breakdown: breakdown,
                goalPeriod: goalPeriod,
                periodAnchor: periodAnchor,
                isCurrentPeriod: isCurrentPeriod
            )
        )
    }
}
