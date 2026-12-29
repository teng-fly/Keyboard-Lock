import AppKit
import Carbon.HIToolbox
import IOKit.hidsystem

/// Quartz delivers media keys as NX_SYSDEFINED, outside CGEventType's named cases.
enum KeyPolicy {
    static let systemDefined = UInt32(NX_SYSDEFINED)
    static let mask: CGEventMask = [
        CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue,
        CGEventType.flagsChanged.rawValue, systemDefined
    ].reduce(0) { $0 | (CGEventMask(1) << $1) }

    static func suppress(_ type: UInt32, subtype: Int32? = nil) -> Bool {
        switch type {
        case CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue,
             CGEventType.flagsChanged.rawValue:
            return true
        case systemDefined:
            // Includes all media key codes and both edges, including auto-repeat.
            // Preserve auxiliary mouse buttons and power/sleep notifications.
            return subtype == NX_SUBTYPE_AUX_CONTROL_BUTTONS || subtype == NX_SUBTYPE_EJECT_KEY
        default:
            return false
        }
    }

    static func suppress(_ type: CGEventType, event: CGEvent) -> Bool {
        // Never ask for a character, key code, or the media-key payload.
        let subtype = type.rawValue == systemDefined
            ? NSEvent(cgEvent: event).map { Int32($0.subtype.rawValue) } : nil
        return suppress(type.rawValue, subtype: subtype)
    }

    static func hasCoverage(_ info: CGEventTapInformation, at location: CGEventTapLocation,
                            pid: pid_t) -> Bool {
        info.tappingProcess == pid && info.processBeingTapped == 0 && info.enabled &&
            info.tapPoint == location && info.options == .defaultTap &&
            (info.eventsOfInterest & mask) == mask
    }
}

@MainActor
protocol KeyTap: AnyObject {
    var enabled: Bool { get }
    func close()
}

@MainActor
private final class QuartzKeyTap: KeyTap {
    private let port: CFMachPort
    private let source: CFRunLoopSource

    init?(_ location: CGEventTapLocation) {
        guard let port = CGEvent.tapCreate(
            tap: location, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: KeyPolicy.mask,
            callback: { _, type, event, _ in
                // A disabled tap stays disabled. The session watchdog will remove the curtain.
                KeyPolicy.suppress(type, event: event) ? nil : Unmanaged.passUnretained(event)
            }, userInfo: nil
        ) else { return nil }
        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0) else {
            CFMachPortInvalidate(port)
            return nil
        }
        self.port = port
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)

        // macOS may silently remove disallowed bits when creating a tap.
        guard enabled, Self.coversKeyboard(at: location) else {
            close()
            return nil
        }
    }

    private static func coversKeyboard(at location: CGEventTapLocation) -> Bool {
        var count: UInt32 = 0
        guard CGGetEventTapList(0, nil, &count) == .success, count > 0 else { return false }
        var taps = [CGEventTapInformation](repeating: .init(), count: Int(count) + 4)
        guard CGGetEventTapList(UInt32(taps.count), &taps, &count) == .success else { return false }
        return taps.prefix(Int(count)).contains {
            KeyPolicy.hasCoverage($0, at: location, pid: getpid())
        }
    }

    var enabled: Bool { CFMachPortIsValid(port) && CGEvent.tapIsEnabled(tap: port) }

    func close() {
        CGEvent.tapEnable(tap: port, enable: false)
        CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        CFRunLoopSourceInvalidate(source)
        CFMachPortInvalidate(port)
    }
}

@MainActor
final class KeyboardFilter {
    enum Failure: String, Error {
        case permission = "请先在「隐私与安全 → 辅助功能」中允许键盘清洁锁。"
        case secureInput = "系统正在使用安全输入。请退出密码输入框后重试。"
        case unavailable = "无法拦截全部键盘事件。请检查辅助功能授权，退出并重新打开应用。"
        case interrupted = "按键拦截已中断，清洁已结束。请停止擦拭。"
    }

    private let trusted: () -> Bool
    private let secureInput: () -> Bool
    private let makeTap: (CGEventTapLocation) -> KeyTap?
    private var tap: KeyTap?
    private var nextPermissionCheck: TimeInterval = 0

    init(trusted: @escaping () -> Bool = { AXIsProcessTrusted() },
         secureInput: @escaping () -> Bool = { IsSecureEventInputEnabled() },
         makeTap: @escaping (CGEventTapLocation) -> KeyTap? = { QuartzKeyTap($0) }) {
        self.trusted = trusted
        self.secureInput = secureInput
        self.makeTap = makeTap
    }

    var active: Bool { active(at: ProcessInfo.processInfo.systemUptime) }

    func active(at now: TimeInterval) -> Bool {
        guard tap?.enabled == true, !secureInput() else { return false }
        // Check the tap every tick, but avoid querying Accessibility 20 times a second.
        if now >= nextPermissionCheck {
            guard trusted() else { return false }
            nextPermissionCheck = now + 1
        }
        return true
    }

    func start() -> Failure? {
        if active { return nil }
        stop()
        guard trusted() else { return .permission }
        guard !secureInput() else { return .secureInput }
        // Ask for the earliest available insertion point. Ordinary accounts may
        // only have access to the session tap. Both must cover the entire mask.
        for location in [CGEventTapLocation.cghidEventTap, .cgSessionEventTap] {
            guard let candidate = makeTap(location) else { continue }
            guard candidate.enabled else { candidate.close(); continue }
            tap = candidate
            nextPermissionCheck = ProcessInfo.processInfo.systemUptime + 1
            return nil
        }
        return .unavailable
    }

    func stop() {
        tap?.close()
        tap = nil
    }
}
