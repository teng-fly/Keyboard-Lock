import SwiftUI
import AppKit

struct CleaningHint: View {
    let seconds: Int
    let holding: Bool
    let progress: Double

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().stroke(.white.opacity(0.14), lineWidth: 3)
                Circle().trim(from: 0, to: progress)
                    .stroke(Color.mint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "lock.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Color.mint)
            }
            .frame(width: 54, height: 54)
            Text(seconds <= 5 ? "即将解锁，请停止擦拭" : "键盘已锁定")
                .font(.system(size: 17, weight: .medium))
            Text(String(format: "%02d:%02d", seconds / 60, seconds % 60))
                .font(.system(size: 38, weight: .medium, design: .rounded))
                .monospacedDigit()
            Text(holding ? "继续按住即可解锁" : "长按鼠标左键或触控板 2 秒即可解锁")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.7))
        }
        .foregroundStyle(.white)
        .padding(30)
        .accessibilityElement(children: .combine)
    }
}

/// Cursor rectangles are confined to our own windows. No global hide/unhide count to balance.
private final class BlackView: NSView {
    private let blank = NSCursor(image: NSImage(size: NSSize(width: 1, height: 1)), hotSpot: .zero)

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: blank)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class Curtain: NSWindow {
    var onPress: ((Bool) -> Void)?
    private let hint = NSHostingView(rootView: CleaningHint(seconds: 0, holding: false, progress: 0))
    override var canBecomeKey: Bool { true }

    init(screen: NSScreen) {
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        hasShadow = false
        isOpaque = true
        backgroundColor = .black
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        level = .screenSaver
        setFrame(screen.frame, display: false)

        let black = BlackView(frame: NSRect(origin: .zero, size: screen.frame.size))
        contentView = black
        hint.isHidden = true
        hint.translatesAutoresizingMaskIntoConstraints = false
        black.addSubview(hint)
        NSLayoutConstraint.activate([
            hint.centerXAnchor.constraint(equalTo: black.centerXAnchor),
            hint.centerYAnchor.constraint(equalTo: black.centerYAnchor)
        ])
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown: onPress?(true)
        case .leftMouseUp: onPress?(false)
        // Absorb clicks and any keys dispatched directly to this window.
        case .keyDown, .keyUp, .flagsChanged, .rightMouseDown, .rightMouseUp, .scrollWheel: break
        default: super.sendEvent(event)
        }
    }

    func update(_ countdown: Countdown, now: TimeInterval) {
        guard countdown.showsHint(at: now) else {
            if !hint.isHidden { hint.isHidden = true }
            return
        }
        let seconds = countdown.secondsLeft(at: now)
        if hint.isHidden || hint.rootView.seconds != seconds ||
            hint.rootView.holding != countdown.holding || countdown.holding {
            hint.rootView = CleaningHint(seconds: seconds, holding: countdown.holding,
                                         progress: countdown.progress(at: now))
            hint.isHidden = false
        }
    }
}
