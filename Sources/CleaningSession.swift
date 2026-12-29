import AppKit
import IOKit.pwr_mgt

@MainActor
final class CleaningSession: NSObject {
    private let filter = KeyboardFilter()
    private var curtains: [Curtain] = []
    private var countdown: Countdown?
    private var timer: Timer?
    private var assertion: IOPMAssertionID = 0
    private var previousOptions: NSApplication.PresentationOptions?
    private var activationDeadline: TimeInterval?
    var onFinish: ((String?) -> Void)?
    var running: Bool { countdown != nil }
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    override init() {
        super.init()
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
                     NSWorkspace.screensDidSleepNotification] {
            workspace.addObserver(self, selector: #selector(interrupted), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted),
                    name: NSApplication.didResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                    name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    static var cleaningOptions: NSApplication.PresentationOptions {
        var options: NSApplication.PresentationOptions = [
            .hideDock, .hideMenuBar, .disableProcessSwitching,
            .disableHideApplication, .disableCursorLocationAssistance
        ]
        #if compiler(>=6.4)
        if #available(macOS 27.0, *) { options.insert(.disableScreenCornerInteractions) }
        #endif
        return options
    }

    func start(duration: CleaningDuration) {
        guard !running else { return }
        guard !NSScreen.screens.isEmpty else {
            onFinish?("没有可用的显示器，请重试。")
            return
        }
        if let failure = filter.start() {
            onFinish?(failure.rawValue)
            return
        }
        countdown = Countdown(duration: duration, now: now)
        activationDeadline = now + 1.5
        let watchdog = Timer(timeInterval: 0.05, target: self, selector: #selector(tick),
                             userInfo: nil, repeats: true)
        timer = watchdog
        RunLoop.main.add(watchdog, forMode: .common)

        // A black window keeps the desktop session intact. Do not sleep or wake the Mac.
        let result = IOPMAssertionCreateWithDescription(kIOPMAssertPreventUserIdleDisplaySleep as CFString,
            "键盘清洁中" as CFString, nil, nil, nil, Double(duration.rawValue) + 1,
            kIOPMAssertionTimeoutActionTurnOff as CFString, &assertion)
        guard result == kIOReturnSuccess else {
            stop(error: "无法保持显示器唤醒，清洁未开始。")
            return
        }
        previousOptions = NSApp.presentationOptions
        NSApp.presentationOptions = Self.cleaningOptions
        NSApp.activate(ignoringOtherApps: true)
        screensChanged()
        tick()
    }

    @objc private func screensChanged() {
        guard running else { return }
        let screens = NSScreen.screens
        guard !screens.isEmpty else { interrupted(); return }
        if screens.map(\.frame) == curtains.map(\.frame) { return }
        let old = curtains
        curtains = screens.map { screen in
            let window = Curtain(screen: screen)
            // Wait until we own keyboard focus before giving a visual signal to start wiping.
            if activationDeadline != nil { window.alphaValue = 0 }
            window.onPress = { [weak self] down in self?.mouse(down) }
            window.orderFrontRegardless()
            return window
        }
        curtains.first?.makeKeyAndOrderFront(nil)
        old.forEach { $0.orderOut(nil) }
    }

    private func mouse(_ down: Bool) {
        if down { countdown?.press(at: now) } else { countdown?.release(at: now) }
        tick()
    }

    @objc private func tick() {
        guard running else { return }
        // Fail visibly if macOS disables the filter or secure input takes over.
        let time = now
        guard filter.active(at: time) else {
            stop(error: KeyboardFilter.Failure.interrupted.rawValue)
            return
        }
        let focused = NSApp.isActive && curtains.contains { $0.isKeyWindow && $0.isVisible }
        if let deadline = activationDeadline {
            guard focused else {
                if time >= deadline { stop(error: "没有取得键盘焦点，清洁未开始。请重新点按图标。") }
                return
            }
            activationDeadline = nil
            curtains.forEach { $0.alphaValue = 1 }
        } else if !focused {
            // Never leave a black cover above another application receiving keystrokes.
            interrupted()
            return
        }
        if countdown?.holding == true, NSEvent.pressedMouseButtons & 1 == 0 {
            countdown?.release(at: time)
        }
        guard let clock = countdown else { return }
        if clock.finished(at: time) {
            stop()
            return
        }
        curtains.forEach { $0.update(clock, now: time) }
    }

    @objc private func interrupted() { stop(interrupted: true) }

    func stop(interrupted: Bool = false, error: String? = nil) {
        guard running else { return }
        countdown = nil
        activationDeadline = nil
        timer?.invalidate()
        timer = nil
        filter.stop()
        if let previousOptions { NSApp.presentationOptions = previousOptions }
        previousOptions = nil
        if assertion != 0 {
            IOPMAssertionRelease(assertion)
            assertion = 0
        }
        curtains.forEach { $0.orderOut(nil) }
        curtains.removeAll()
        // Let macOS restore focus. We never enumerate or control another app.
        if !interrupted, error == nil, NSApp.isActive { NSApp.deactivate() }
        onFinish?(error)
    }
}
