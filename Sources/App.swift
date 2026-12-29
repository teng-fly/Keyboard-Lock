import SwiftUI

#if !TESTING
@main
#endif
@MainActor
final class KeyWipe: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private lazy var panel = SettingsPanel(settings: settings)
    private let settings = Settings()
    private let session = CleaningSession()

    static func main() {
        let application = NSApplication.shared
        let delegate = KeyWipe()
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel("键盘清洁锁")
            button.setAccessibilityHelp("单击开始清洁，右键打开设置")
        }
        updateIcon()

        settings.start = { [weak self] in self?.start() }
        panel.onDismiss = { [weak self] in self?.updateIcon() }
        session.onFinish = { [weak self] message in
            self?.updateIcon()
            if let message { self?.showSettings(error: message) }
        }
        if !UserDefaults.standard.bool(forKey: "introducedKeyboardFilter") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.showSettings() }
        }
    }

    private func updateIcon() {
        let button = statusItem.button
        if session.running {
            button?.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: "提前结束清洁")
            button?.toolTip = "正在清洁，单击结束"
        } else {
            button?.image = Self.menuIcon()
            button?.toolTip = "键盘清洁锁 · 单击开始清洁（\(settings.duration.label)），右键打开设置"
        }
    }

    static func menuIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 22, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let body = NSBezierPath(roundedRect: NSRect(x: 1.3, y: 2.3, width: 18.4, height: 11.4),
                                    xRadius: 2.2, yRadius: 2.2)
            body.lineWidth = 1.35
            body.stroke()
            for row in 0...2 {
                for key in 0...4 {
                    if row == 0 && (2...3).contains(key) { continue }
                    let width: CGFloat = row == 0 && key == 1 ? 8 : 1.8
                    let rect = NSRect(x: 3.4 + CGFloat(key) * 3.1, y: 4.5 + CGFloat(row) * 2.8,
                                      width: width, height: 1.55)
                    NSBezierPath(roundedRect: rect, xRadius: 0.45, yRadius: 0.45).fill()
                }
            }
            if let context = NSGraphicsContext.current?.cgContext {
                context.saveGState()
                context.setBlendMode(.clear)
                context.fillEllipse(in: NSRect(x: 13.6, y: 9.6, width: 9.2, height: 9.2))
                context.restoreGState()
            }
            let sparkle = NSBezierPath()
            sparkle.move(to: NSPoint(x: 18.2, y: 18))
            sparkle.curve(to: NSPoint(x: 22, y: 14.2), controlPoint1: NSPoint(x: 19.1, y: 15.0),
                          controlPoint2: NSPoint(x: 19.1, y: 15.0))
            sparkle.curve(to: NSPoint(x: 18.2, y: 10.4), controlPoint1: NSPoint(x: 19.1, y: 13.3),
                          controlPoint2: NSPoint(x: 19.1, y: 13.3))
            sparkle.curve(to: NSPoint(x: 14.4, y: 14.2), controlPoint1: NSPoint(x: 17.3, y: 13.3),
                          controlPoint2: NSPoint(x: 17.3, y: 13.3))
            sparkle.curve(to: NSPoint(x: 18.2, y: 18), controlPoint1: NSPoint(x: 17.3, y: 15.0),
                          controlPoint2: NSPoint(x: 17.3, y: 15.0))
            sparkle.fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "键盘清洁锁"
        return image
    }

    @objc private func clicked() {
        if session.running { session.stop(); return }
        let event = NSApp.currentEvent
        let preferences = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if preferences {
            if panel.isVisible { panel.orderOut(nil) }
            else { showSettings(click: NSEvent.mouseLocation) }
        } else {
            start()
        }
    }

    private func showSettings(error: String? = nil, click: NSPoint? = nil) {
        guard let button = statusItem.button, !session.running else { return }
        settings.refresh()
        settings.error = error
        panel.present(below: button, click: click)
        if panel.isVisible { UserDefaults.standard.set(true, forKey: "introducedKeyboardFilter") }
    }

    private func start() {
        guard AXIsProcessTrusted() else {
            showSettings()
            return
        }
        panel.orderOut(nil)
        session.start(duration: settings.duration)
        updateIcon()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        session.stop(interrupted: true)
    }
}
