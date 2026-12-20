import Foundation

struct CaffeinateState: Equatable {
    var isActive: Bool
    var duration: CaffeinateDuration
    var preventDisplaySleep: Bool
    var startedAt: Date?
    var endsAt: Date?

    static let inactive = CaffeinateState(
        isActive: false,
        duration: .default,
        preventDisplaySleep: false,
        startedAt: nil,
        endsAt: nil
    )

    func remainingTime(at now: Date) -> TimeInterval? {
        guard isActive, let endsAt else { return nil }
        return max(0, endsAt.timeIntervalSince(now))
    }

    func elapsedTime(at now: Date) -> TimeInterval? {
        guard isActive, let startedAt else { return nil }
        return max(0, now.timeIntervalSince(startedAt))
    }

    var statusText: String {
        isActive ? "スリープ防止中" : "停止中"
    }

    func timeText(at now: Date) -> String? {
        guard isActive else { return nil }
        if duration == .unlimited {
            guard let elapsed = elapsedTime(at: now) else { return nil }
            return "経過時間：\(Self.formatHMS(elapsed))"
        }
        guard let remaining = remainingTime(at: now) else { return nil }
        return "残り時間：\(Self.formatHMS(remaining))"
    }

    static func formatHMS(_ interval: TimeInterval) -> String {
        let total = Int(interval.rounded(.down))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}
