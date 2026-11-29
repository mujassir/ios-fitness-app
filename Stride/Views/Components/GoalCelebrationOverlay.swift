import SwiftUI
import UIKit

/// Party-popper burst shown once per achieved goal (tab × period × calendar anchor).
/// Production: only the **current** day / week / month, after a short delay, one-shot keys.
/// TEMPORARY Debug: `debugCelebratePastPeriods` also allows past periods;
/// `debugCelebrateEveryVisit` replays on every visit (skips one-shot keys).
struct GoalCelebrationModifier: ViewModifier {
    @Environment(AppModel.self) private var model
    let tabs: [ActivityTab]
    let breakdown: ActivityStatsBreakdown
    let goalPeriod: GoalPeriod
    let periodAnchor: Date
    /// False when the user is browsing an earlier day, week, or month.
    let isCurrentPeriod: Bool
    /// Reserved for future tuning; current behavior always uses fixed screen center.
    let burstOrigin: CGPoint?

    @State private var pendingTitles: [String] = []
    @State private var showOverlay = false
    @State private var burstProgress: CGFloat = 0
    @State private var particles: [CelebrationParticle] = []
    @State private var overlayCenter: CGPoint = .zero
    @State private var pendingTask: Task<Void, Never>?
    @State private var dismissTask: Task<Void, Never>?

    private static let appearDelay: Duration = .milliseconds(500)
    /// Short celebratory burst with quick fade-out.
    private static let autoDismissAfter: Duration = .milliseconds(1850)
    private static let burstDuration: TimeInterval = 1.15

    /// Production path requires current period; Debug may override via `debugCelebratePastPeriods`.
    private var allowsCelebration: Bool {
        isCurrentPeriod || DebugFlags.debugCelebratePastPeriods
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                if showOverlay {
                    GeometryReader { geo in
                        let frame = geo.frame(in: .global)
                        let screenCenter = CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY)
                        let center = CGPoint(x: screenCenter.x - frame.minX, y: screenCenter.y - frame.minY)
                        ZStack {
                            VStack(spacing: 10) {
                                Text("🎉")
                                    .font(.system(size: 44))
                                    .scaleEffect(0.8 + 0.2 * burstProgress)
                                    .opacity(0.5 + 0.5 * burstProgress)
                                    .animation(
                                        .spring(response: 0.42, dampingFraction: 0.62),
                                        value: burstProgress
                                    )
                                Text("Goal reached!")
                                    .font(.title2.bold())
                                Text(pendingTitles.joined(separator: " · "))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(.horizontal, 28)
                            .padding(.vertical, 22)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .padding(.horizontal, 40)
                            .position(center)
                            .transition(.scale.combined(with: .opacity))
                            .onTapGesture { dismiss() }

                            // Keep particles above the card so the burst is always visible.
                            ForEach(particles) { particle in
                                let p = particleProgress(for: particle)
                                Text(particle.emoji)
                                    .font(.system(size: particle.size))
                                    .rotationEffect(.degrees(particle.spin * p))
                                    .scaleEffect(0.35 + (particle.endScale - 0.35) * p)
                                    .position(
                                        x: particle.start.x + (particle.end.x - particle.start.x) * p,
                                        y: particle.start.y + (particle.end.y - particle.start.y) * p
                                    )
                                    .opacity(max(0, 1 - p))
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { dismiss() }
                        .frame(width: geo.size.width, height: geo.size.height)
                        .onAppear { overlayCenter = center }
                        .onChange(of: frame) { _, _ in
                            overlayCenter = center
                        }
                    }
                    .allowsHitTesting(true)
                }
            }
            .onAppear { scheduleEvaluate() }
            .onChange(of: celebrationToken) { _, _ in scheduleEvaluate() }
            .onDisappear {
                cancelPending()
                cancelAutoDismiss()
            }
            .sensoryFeedback(.success, trigger: showOverlay)
    }

    private var celebrationToken: String {
        tabs.map(\.rawValue).joined(separator: ",")
            + "|\(goalPeriod.rawValue)|\(periodAnchor.timeIntervalSince1970)"
            + "|\(allowsCelebration)|\(DebugFlags.debugCelebrateEveryVisit)"
            + "|\(Int(breakdown.totals.steps))"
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

    private func cancelAutoDismiss() {
        dismissTask?.cancel()
        dismissTask = nil
    }

    private func evaluate() {
        guard allowsCelebration, !showOverlay else { return }
        let replay = DebugFlags.debugCelebrateEveryVisit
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
            if !replay {
                guard !model.settings.hasCelebrated(key) else { continue }
            }
            newly.append(tab.title)
            keys.append(key)
        }
        guard !newly.isEmpty else { return }
        if !replay {
            for key in keys {
                model.settings.markCelebrated(key)
            }
        }
        pendingTitles = newly
        particles = []
        burstProgress = 0
        withAnimation(.spring(response: 0.4, dampingFraction: 0.84)) {
            showOverlay = true
        }
        // Wait for overlay layout so particle origin uses real on-screen center.
        Task { @MainActor in
            await Task.yield()
            spawnParticles()
            withAnimation(.easeOut(duration: Self.burstDuration)) {
                burstProgress = 1
            }
        }
        scheduleAutoDismiss()
    }

    private func scheduleAutoDismiss() {
        cancelAutoDismiss()
        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: Self.autoDismissAfter)
            guard !Task.isCancelled else { return }
            dismiss()
        }
    }

    private func dismiss() {
        cancelAutoDismiss()
        withAnimation(.easeOut(duration: 0.22)) {
            showOverlay = false
            burstProgress = 0
            particles = []
            pendingTitles = []
        }
    }

    private func spawnParticles() {
        let fallback = CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY)
        let origin = overlayCenter == .zero ? fallback : overlayCenter
        // Party-popper language, tuned down a bit per feedback.
        let emojis = ["🎉", "🎉", "✨", "⭐️", "💥"]
        particles = (0..<30).map { index in
            // Symmetric burst around the center so the effect reads truly centered.
            let angle = Double.random(in: 0...360) * .pi / 180
            let distance = CGFloat.random(in: 95...210)
            let end = CGPoint(
                x: origin.x + CGFloat(cos(angle)) * distance,
                y: origin.y + CGFloat(sin(angle)) * distance
            )
            return CelebrationParticle(
                id: index,
                emoji: emojis[index % emojis.count],
                start: origin,
                end: end,
                size: CGFloat.random(in: 20...34),
                spin: Double.random(in: -160...160),
                endScale: CGFloat.random(in: 0.9...1.2),
                delay: Double(index) * 0.014
            )
        }
    }

    private func particleProgress(for particle: CelebrationParticle) -> CGFloat {
        guard particle.delay > 0 else { return burstProgress }
        let adjusted = (burstProgress - CGFloat(particle.delay)) / max(0.001, 1 - CGFloat(particle.delay))
        return min(max(adjusted, 0), 1)
    }
}

private struct CelebrationParticle: Identifiable {
    let id: Int
    let emoji: String
    let start: CGPoint
    let end: CGPoint
    let size: CGFloat
    let spin: Double
    let endScale: CGFloat
    let delay: Double
}

extension View {
    func celebrateGoals(
        tabs: [ActivityTab],
        breakdown: ActivityStatsBreakdown,
        goalPeriod: GoalPeriod,
        periodAnchor: Date,
        isCurrentPeriod: Bool,
        burstOrigin: CGPoint? = nil
    ) -> some View {
        modifier(
            GoalCelebrationModifier(
                tabs: tabs,
                breakdown: breakdown,
                goalPeriod: goalPeriod,
                periodAnchor: periodAnchor,
                isCurrentPeriod: isCurrentPeriod,
                burstOrigin: burstOrigin
            )
        )
    }
}
