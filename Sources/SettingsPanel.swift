import SwiftUI

/// Screen coordinates have their origin at the bottom left. Never use the region
/// occupied by the notch, even with auto-hide or during a menu bar animation.
enum PanelLayout {
    static func frame(size: CGSize, anchor: CGRect, display: CGRect, visible: CGRect,
                      safeTop: CGFloat, menuHeight: CGFloat) -> CGRect {
        let margin: CGFloat = 8
        let available = visible.insetBy(dx: margin, dy: margin)
        let top = min(available.maxY, display.maxY - max(safeTop, menuHeight) - margin,
                      anchor.minY - margin)
        let width = min(size.width, available.width)
        let x = min(max((anchor.midX - width / 2).rounded(), available.minX), available.maxX - width)
        let height = min(size.height, max(0, top - available.minY))
        return CGRect(x: x, y: top - height, width: width, height: height)
    }
}

final class SettingsPanel: NSPanel {
    private static let cornerRadius: CGFloat = 19
    private let host: NSHostingView<SettingsView>
    private weak var button: NSStatusBarButton?
    private var clickLocation: NSPoint?
    var onDismiss: (() -> Void)?

    override var canBecomeKey: Bool { true }

    // Behind-window blur is composited separately from the content layer.
    // AppKit uses this alpha mask for both the material and the window shadow.
    private static func backgroundMask(radius: CGFloat) -> NSImage {
        let side = 2 * radius + 1
        let mask = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        mask.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        mask.resizingMode = .stretch
        return mask
    }

    init(settings: Settings) {
        host = NSHostingView(rootView: SettingsView(settings: settings))
        super.init(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        title = "键盘清洁锁"
        isReleasedWhenClosed = false
        isRestorable = false
        hidesOnDeactivate = true
        level = .popUpMenu
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        let material = NSVisualEffectView()
        material.material = .popover
        material.blendingMode = .behindWindow
        material.state = .active
        contentView = material
        material.maskImage = Self.backgroundMask(radius: Self.cornerRadius)
        // NSVisualEffectView's mask does not apply to its subviews.
        host.wantsLayer = true
        host.layer?.cornerRadius = Self.cornerRadius
        host.layer?.masksToBounds = true
        host.sizingOptions = [.intrinsicContentSize]
        material.addSubview(host)
        host.autoresizingMask = [.width, .height]
        settings.needsLayout = { [weak self] in
            DispatchQueue.main.async { [weak self] in
                if let self, self.isVisible { self.position() }
            }
        }
    }

    func present(below button: NSStatusBarButton, click: NSPoint? = nil) {
        self.button = button
        clickLocation = click
        position()
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
        // The status item can move while the menu bar is settling on first launch.
        DispatchQueue.main.async { [weak self] in
            if let self, self.isVisible { self.position() }
        }
    }

    var preferredSize: NSSize { host.fittingSize }

    private func position() {
        guard let button else { return }
        let rect = button.window?.convertToScreen(button.convert(button.bounds, to: nil))
        let point = clickLocation ?? rect.map { NSPoint(x: $0.midX, y: $0.midY) } ?? NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) })
                ?? button.window?.screen ?? NSScreen.main else { return }
        let menuHeight = NSStatusBar.system.thickness
        let anchor: NSRect
        if let rect, rect.insetBy(dx: -3, dy: -3).contains(point),
           rect.midY >= screen.frame.maxY - max(menuHeight, screen.safeAreaInsets.top) - 6 {
            anchor = rect
        } else {
            anchor = NSRect(x: point.x, y: screen.frame.maxY - menuHeight, width: 0, height: menuHeight)
        }
        let frame = PanelLayout.frame(size: preferredSize, anchor: anchor, display: screen.frame,
                                      visible: screen.visibleFrame, safeTop: screen.safeAreaInsets.top,
                                      menuHeight: menuHeight)
        setFrame(frame, display: true)
        host.frame = NSRect(origin: .zero, size: frame.size)
        invalidateShadow()
    }

    override func resignKey() {
        super.resignKey()
        orderOut(nil)
        onDismiss?()
    }

    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}
