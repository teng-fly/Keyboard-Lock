import SwiftUI
import ServiceManagement

@MainActor
final class Settings: ObservableObject {
    @Published var duration: CleaningDuration {
        didSet { UserDefaults.standard.set(duration.rawValue, forKey: "seconds") }
    }
    @Published var launchAtLogin = false
    @Published var error: String? {
        didSet { needsLayout?() }
    }
    var needsLayout: (() -> Void)?
    var start: () -> Void = {}

    init() {
        duration = CleaningDuration(saved: UserDefaults.standard.integer(forKey: "seconds"))
    }

    func refresh() {
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func setLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        error = nil
        do {
            if enabled {
                if service.status != .requiresApproval { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else {
                try service.unregister()
            }
        } catch {
            self.error = "无法更改登录项，请在系统设置的「登录项与扩展」中查看。"
        }
        launchAtLogin = service.status == .enabled
    }
}

private struct ActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .foregroundStyle(.white)
            .background(
                LinearGradient(colors: [Color(red: 0.02, green: 0.54, blue: 0.51),
                                        Color(red: 0.01, green: 0.45, blue: 0.45)],
                               startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct SettingsView: View {
    @ObservedObject var settings: Settings
    @Environment(\.colorScheme) private var scheme
    private var accent: Color {
        scheme == .dark ? .mint : Color(red: 0, green: 0.44, blue: 0.43)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 56, height: 56).padding(.leading, -5)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("键盘清洁锁").font(.system(size: 19, weight: .semibold))
                    Text("单击菜单栏图标开始，右键打开设置")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            preferences

            if let error = settings.error {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .font(.callout).fixedSize(horizontal: false, vertical: true)
            }

            Button(action: settings.start) {
                Label("开始清洁", systemImage: "lock.fill")
            }
            .buttonStyle(ActionStyle())

            HStack {
                Toggle("登录时启动", isOn: Binding(get: { settings.launchAtLogin },
                                                   set: settings.setLogin))
                    .toggleStyle(.checkbox).tint(accent)
                Spacer()
                Button("退出") { NSApp.terminate(nil) }
                    .help("退出键盘清洁锁")
            }
            .font(.system(size: 12))
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20).padding(.top, 15).padding(.bottom, 18)
        .frame(width: 344)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var preferences: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("自动解锁").fontWeight(.medium)
                Picker("自动解锁", selection: $settings.duration) {
                    ForEach(CleaningDuration.allCases, id: \.self) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.segmented).labelsHidden().controlSize(.large)
                .frame(maxWidth: .infinity)
            }
            instruction(symbol: "computermouse.fill", title: "提前解锁",
                        message: "长按鼠标左键或触控板 2 秒。")
            Text("清洁时显示纯黑画面，不触发系统锁屏。按键仅在本窗口内处理，无需访问其他应用。")
                .font(.system(size: 12)).lineSpacing(2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func instruction(symbol: String, title: String, message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol).font(.system(size: 16))
                .frame(width: 22, height: 18)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).fontWeight(.semibold)
                Text(message).font(.system(size: 12)).lineSpacing(2)
                    .foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(accent)
        .padding(12)
        .background(accent.opacity(scheme == .dark ? 0.12 : 0.08),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
