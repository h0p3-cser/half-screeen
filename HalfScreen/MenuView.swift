import SwiftUI

struct MenuView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("启用自动铺满", isOn: $model.isEnabled)

            VStack(alignment: .leading, spacing: 6) {
                Text("健康区（从右边起）")
                    .foregroundStyle(.secondary)
                HStack {
                    TextField("宽", value: $model.healthyWidth, format: .number)
                    Text("×")
                    TextField("高", value: $model.healthyHeight, format: .number)
                }
                Text(model.resolvedSizeDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(model.diagnosticsText)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            .padding(.vertical, 4)

            Button("把当前窗口铺满健康区") {
                model.clampFocusedWindow()
            }
            .disabled(!model.isTrusted)

            Toggle("登录时启动", isOn: Binding(
                get: { model.launchAtLogin },
                set: { model.toggleLaunchAtLogin($0) }
            ))

            if !model.isTrusted {
                Divider()
                Text("需要辅助功能权限，才能在你按下全屏时改其他 App 的窗口大小。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("打开系统设置…") {
                    model.promptForTrustIfNeeded()
                    model.openAccessibilitySettings()
                }
            }

            Divider()
            Button("退出") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(12)
        .frame(width: 320)
    }
}
