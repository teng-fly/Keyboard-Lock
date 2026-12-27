import AppKit
import IOKit.hidsystem

/// Only events delivered to our own foreground application reach this filter.
enum KeyPolicy {
    static func suppress(_ type: NSEvent.EventType, subtype: Int32? = nil) -> Bool {
        if type == .keyDown || type == .keyUp || type == .flagsChanged { return true }
        guard type == .systemDefined else { return false }
        return subtype == NX_SUBTYPE_AUX_CONTROL_BUTTONS || subtype == NX_SUBTYPE_EJECT_KEY
    }
}

@MainActor
final class KeyboardFilter {
    private var monitor: Any?
    var active: Bool { monitor != nil }

    func start() -> Bool {
        guard !active else { return true }
        monitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .flagsChanged, .systemDefined]
        ) { event in
            let subtype = event.type == .systemDefined ? Int32(event.subtype.rawValue) : nil
            return KeyPolicy.suppress(event.type, subtype: subtype) ? nil : event
        }
        return active
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
