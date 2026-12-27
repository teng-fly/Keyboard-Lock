import Foundation

enum CleaningDuration: Int, CaseIterable {
    case halfMinute = 30, minute = 60, twoMinutes = 120, fiveMinutes = 300

    init(saved: Int) {
        self = Self(rawValue: saved) ?? .twoMinutes
    }

    var label: String { rawValue < 60 ? "30 秒" : "\(rawValue / 60) 分钟" }
}

/// All instants use system uptime. An actual computer sleep cancels the session.
struct Countdown {
    static let holdTime: TimeInterval = 2
    private let deadline: TimeInterval
    private var mouseDownAt: TimeInterval?
    private var completedHold = false
    private var hintUntil: TimeInterval = 0

    init(duration: CleaningDuration, now: TimeInterval) {
        deadline = now + Double(duration.rawValue)
    }

    mutating func press(at now: TimeInterval) {
        mouseDownAt = now
    }

    mutating func release(at now: TimeInterval) {
        guard mouseDownAt != nil else { return }
        // Remember a hold that reached the threshold between two timer ticks.
        completedHold = progress(at: now) >= 1
        mouseDownAt = nil
        hintUntil = now + 2.5
    }

    var holding: Bool { mouseDownAt != nil }

    func progress(at now: TimeInterval) -> Double {
        guard let start = mouseDownAt else { return 0 }
        return min(1, max(0, (now - start) / Self.holdTime))
    }

    func secondsLeft(at now: TimeInterval) -> Int {
        max(0, Int(ceil(deadline - now)))
    }

    func finished(at now: TimeInterval) -> Bool {
        completedHold || now >= deadline || progress(at: now) >= 1
    }

    func showsHint(at now: TimeInterval) -> Bool {
        holding || now < hintUntil || secondsLeft(at: now) <= 5
    }
}
