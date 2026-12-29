import KeyboardShortcuts
import SwiftUI
import ErgoCore
import ErgoPluginKit

struct WindowManagerPage: View {
    let services: CoreServices
    @Bindable var settings: WindowManagerSettings

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.5)) { _ in
            let hasAccessibility = services.permissions.status(.accessibility) == .granted
            Form {
                if !hasAccessibility {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("需要“辅助功能”权限")
                                    .font(.headline)
                                Text("窗口管理需要通过系统辅助功能 API 调整当前聚焦窗口的位置与大小。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("打开系统设置") {
                                services.permissions.openSystemSettings(for: .accessibility)
                            }
                        }
                    }
                }

                Section("通用") {
                    Toggle("启用窗口管理快捷键", isOn: $settings.value.enabled)
                    Toggle("调整窗口时显示提示 (HUD)", isOn: $settings.value.showHUD)
                    LabeledContent("窗口间距 \(Int(settings.value.gap)) pt") {
                        Slider(value: $settings.value.gap, in: 0...16, step: 2)
                            .frame(width: 220)
                    }
                }

                ForEach(WindowActionCategory.allCases, id: \.self) { category in
                    Section(category.title) {
                        ForEach(WindowAction.allCases.filter { $0.category == category }) { action in
                            HStack(spacing: 10) {
                                Image(systemName: action.symbolName)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 18)
                                Text(action.title)
                                Spacer()
                                KeyboardShortcuts.Recorder(for: action.shortcutName)
                                    .keyboardShortcutsConflictPolicy(.init(menuItem: .allow))
                                    .disabled(!settings.value.enabled)
                            }
                        }
                    }
                }

                Section {
                    Button("恢复默认快捷键") {
                        services.windowManager.resetShortcutsToDefaults()
                    }
                } footer: {
                    Text("默认使用 ⌃⌥ + 方向键进行半屏分屏，⌃⌥Return 铺满全屏，⌃⌥Delete 恢复调整前的位置。")
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle("窗口管理")
    }
}
