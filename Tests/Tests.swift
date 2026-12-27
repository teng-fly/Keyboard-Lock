import AppKit
import SwiftUI

@main
@MainActor
struct Tests {
    static func main() throws {
        for seconds in [-42, 0, 2, 7, 9000, Int.max] {
            precondition(CleaningDuration(saved: seconds) == .twoMinutes)
        }
        for duration in CleaningDuration.allCases {
            let deadline = 16 + Double(duration.rawValue)
            let timer = Countdown(duration: duration, now: 16)
            precondition(timer.secondsLeft(at: 16) == duration.rawValue)
            precondition(!timer.showsHint(at: deadline - 5.01))
            precondition(timer.showsHint(at: deadline - 5))
            precondition(!timer.finished(at: deadline - 0.01))
            precondition(timer.finished(at: deadline))
            precondition(timer.finished(at: deadline + 20))
            precondition(timer.secondsLeft(at: deadline + 20) == 0)
        }

        var timer = Countdown(duration: .minute, now: 1)
        timer.release(at: 2)
        precondition(!timer.showsHint(at: 2))
        timer.press(at: 3)
        precondition(timer.showsHint(at: 3))
        precondition(timer.progress(at: 4) == 0.5)
        timer.release(at: 4.99)
        precondition(!timer.finished(at: 5.1))
        precondition(timer.showsHint(at: 5.1))
        precondition(!timer.showsHint(at: 8))
        timer.press(at: 10)
        precondition(!timer.finished(at: 11.999))
        precondition(timer.finished(at: 12))
        precondition(timer.progress(at: 100) == 1)
        timer.release(at: 12)
        precondition(timer.finished(at: 12.001))

        for type: NSEvent.EventType in [.keyUp, .keyDown, .flagsChanged] {
            precondition(KeyPolicy.suppress(type))
        }
        for type: NSEvent.EventType in [.leftMouseUp, .leftMouseDown, .mouseMoved, .rightMouseDown, .scrollWheel, .appKitDefined] {
            precondition(!KeyPolicy.suppress(type))
        }
        let media = NSEvent.EventType.systemDefined
        precondition(KeyPolicy.suppress(media, subtype: 8))
        precondition(KeyPolicy.suppress(media, subtype: 10))
        precondition(!KeyPolicy.suppress(media, subtype: 7))
        precondition(!KeyPolicy.suppress(media, subtype: 11))
        precondition(!KeyPolicy.suppress(media))
        let filter = KeyboardFilter()
        precondition(!filter.active)
        filter.stop()
        filter.stop()
        precondition(!filter.active)
        print("通过：时长、自动解锁、长按与取消、倒计时提示、按键和媒体键过滤、指针保留、重复清理。")

        testPlacement()
        if CommandLine.arguments.contains("preview") { try previews() }
    }

    static func testPlacement() {
        for dx in [-1920.0, 0.0, 1512.0] {
            for safe in [0.0, 32.0, 44.0] {
                let display = CGRect(x: dx, y: -180, width: 1512, height: 982)
                let menu = max(safe, 24)
                let size = CGSize(width: 344, height: 370)
                for visible in [display, CGRect(x: dx + 66, y: -144, width: 1446, height: 946 - menu)] {
                    for x in [display.minX + 64, display.midX + 175, display.maxX - 29] {
                        let icon = CGRect(x: x - 14, y: display.maxY - 24, width: 28, height: 24)
                        let frame = PanelLayout.frame(size: size, anchor: icon, display: display, visible: visible,
                                                      safeTop: safe, menuHeight: 24)
                        precondition(frame.size == size && visible.contains(frame))
                        precondition(frame.maxY <= display.maxY - menu - 8)
                        precondition(!frame.intersects(icon))
                        if x == display.midX + 175 { precondition(frame.midX == icon.midX) }
                    }
                }
            }
        }
        print("通过：54 种图标位置、刘海高度、菜单栏和显示器组合。")
    }

    // Check the same stretchable alpha mask used for AppKit's behind-window blur.
    static func testPanelCorners(_ panel: SettingsPanel) {
        guard let material = panel.contentView as? NSVisualEffectView,
              let mask = material.maskImage else { fatalError("面板缺少背景遮罩") }
        precondition(!panel.isOpaque && panel.backgroundColor.alphaComponent == 0)
        for height in [panel.preferredSize.height, panel.preferredSize.height + 48] {
            let size = NSSize(width: panel.preferredSize.width, height: height)
            for scale in [1, 2] {
                let w = Int(size.width) * scale, h = Int(height) * scale
                let pixels = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                pixels.size = size
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: pixels)
                mask.draw(in: NSRect(origin: .zero, size: size))
                NSGraphicsContext.restoreGraphicsState()
                func alpha(_ x: Int, _ y: Int) -> CGFloat {
                    pixels.colorAt(x: x, y: y)!.alphaComponent
                }
                for x in [0, w - 1] {
                    for y in [0, h - 1] {
                        precondition(alpha(x, y) == 0)
                        let dx = x == 0 ? scale : -scale, dy = y == 0 ? scale : -scale
                        precondition(alpha(x + 3 * dx, y + 3 * dy) == 0)
                        precondition(alpha(x + 9 * dx, y + 9 * dy) == 1)
                    }
                }
                precondition(alpha(w / 2, h / 2) == 1 && alpha(w / 2, 1) == 1)
            }
        }
        print("通过：面板四角透明，正常和加高尺寸均通过 1× 和 2× 检查。")
    }

    // Offscreen only. No key event injection, event taps, permission prompts or display sleep.
    static func previews() throws {
        let app = NSApplication.shared
        app.applicationIconImage = NSImage(contentsOfFile: "Assets/AppIcon.icns")
        let preferences = Settings()
        for dark in [false, true] {
            let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)!
            app.appearance = appearance
            let panel = SettingsPanel(settings: preferences)
            testPanelCorners(panel)
            let mask = (panel.contentView as! NSVisualEffectView).maskImage!
            let view = SettingsView(settings: preferences)
                .environment(\.colorScheme, dark ? .dark : .light)
                .background(Color(nsColor: .windowBackgroundColor))
                .mask(Image(nsImage: mask).resizable(capInsets: EdgeInsets(
                    top: mask.capInsets.top, leading: mask.capInsets.left,
                    bottom: mask.capInsets.bottom, trailing: mask.capInsets.right)))
                .padding(12)
                .background(dark ? Color.white : Color.black)
            try render(view, name: dark ? "settings-dark" : "settings-light", appearance: appearance)
        }
        let panel = SettingsPanel(settings: preferences)
        let size = panel.preferredSize
        print("面板实际内容", size)
        precondition(size.width == 344 && size.height > 260, "实际尺寸 \(size)")
        let options = CleaningSession.cleaningOptions
        precondition(options.contains([.hideDock, .hideMenuBar, .disableProcessSwitching]))
        precondition(!options.contains(.disableForceQuit))
        let filter = KeyboardFilter()
        for _ in 1...3 {
            precondition(filter.start() && filter.active)
            filter.stop()
            precondition(!filter.active)
        }
        print("通过：三次本地过滤启用和释放。")
        try render(CleaningHint(seconds: 68, holding: true, progress: 0.65).background(Color.black),
                   name: "held", appearance: NSAppearance(named: .darkAqua)!)
        let icon = KeyWipe.menuIcon()
        precondition(icon.isTemplate && icon.size.width == 22)
        try render(Image(nsImage: icon).padding(5).background(Color.white)
                     .environment(\.colorScheme, .light).foregroundStyle(.black),
                   name: "menu", appearance: NSAppearance(named: .aqua)!)
        for screen in NSScreen.screens {
            let window = Curtain(screen: screen)
            precondition(window.frame == screen.frame)
            precondition(!window.isVisible && window.backgroundColor == .black)
            precondition(window.canBecomeKey && window.level == .screenSaver)
            var presses: [Bool] = []
            window.onPress = { presses.append($0) }
            for type: NSEvent.EventType in [.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp] {
                let click = NSEvent.mouseEvent(with: type, location: .zero, modifierFlags: [],
                    timestamp: 0, windowNumber: window.windowNumber, context: nil,
                    eventNumber: 1, clickCount: 1, pressure: 0)!
                window.sendEvent(click)
            }
            precondition(presses == [true, false])
            var clock = Countdown(duration: .minute, now: 1)
            window.update(clock, now: 1)
            let hint = window.contentView!.subviews.first!
            precondition(hint.isHidden)
            clock.press(at: 2)
            window.update(clock, now: 3)
            precondition(!hint.isHidden)
            clock.release(at: 3)
            window.update(clock, now: 8)
            precondition(hint.isHidden)
            window.update(clock, now: 59)
            precondition(!hint.isHidden)
            print("通过：离屏遮罩、鼠标事件、解锁提示", screen.frame)
        }
    }

    static func render<Content: View>(_ content: Content, name: String, appearance: NSAppearance) throws {
        let view = NSHostingView(rootView: content)
        let size = view.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = view
        window.displayIfNeeded()
        view.layoutSubtreeIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { fatalError() }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let data = bitmap.representation(using: .png, properties: [:])!
        try data.write(to: URL(fileURLWithPath: ".build/\(name).png"))
        print(name, size)
    }
}
