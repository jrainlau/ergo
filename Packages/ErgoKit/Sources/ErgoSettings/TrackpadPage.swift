import AppKit
import Carbon.HIToolbox
import SwiftUI
import ErgoCore
import ErgoPluginKit

struct TrackpadPage: View {
    let services: CoreServices
    @Bindable var settings: TrackpadSettings
    @State private var selectedGroup: TrackpadFingerGroup? = nil
    @State private var showAddSheet = false
    @State private var hasAccessibility = true

    private var trackpad: TrackpadGestureService { services.trackpad }

    private var filteredBindingIDs: [UUID] {
        settings.value.bindings
            .filter { selectedGroup == nil || $0.gesture.fingerGroup == selectedGroup }
            .map(\.id)
    }

    var body: some View {
        Form {
            if !hasAccessibility {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("需要“辅助功能”权限")
                                .font(.headline)
                            Text("触发系统组合键需要辅助功能权限来向前台应用发送键盘事件。")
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

            Section {
                Toggle("启用触摸板手势控制", isOn: $settings.value.enabled)
                LabeledContent(String(format: "滑动触发距离 %.0f%%", settings.value.swipeThreshold * 100)) {
                    Slider(value: $settings.value.swipeThreshold, in: 0.08...0.24, step: 0.02)
                        .frame(width: 220)
                }
                LabeledContent(String(format: "固定防误触延时 %.0f ms", settings.value.tipTapHoldDelay * 1000)) {
                    Slider(value: $settings.value.tipTapHoldDelay, in: 0.08...0.36, step: 0.02)
                        .frame(width: 220)
                }
                HStack(spacing: 8) {
                    Text("触控板状态")
                    Spacer()
                    if !trackpad.isHardwareSupported {
                        Text("当前设备不支持多点触控框架")
                            .font(.caption)
                            .foregroundStyle(.red)
                    } else if trackpad.connectedDeviceCount > 0 {
                        Label("已连接 \(trackpad.connectedDeviceCount) 台触控板", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    } else {
                        Text("未检测到外接或内置触控板")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button("重新扫描") {
                        trackpad.restartIfNeeded()
                    }
                    .controlSize(.small)
                }
            } header: {
                Text("通用")
            } footer: {
                Text("“固定防误触延时”控制固定手指需先稳定停留多久后，另一指敲击才算有效；调大可进一步降低双指轻碰或滚动起手时的误触率。")
            }

            Section {
                TrackpadVisualizerView(trackpad: trackpad)
            } header: {
                Text("实时触控测试区")
            } footer: {
                Text("把 1–5 根手指放到触控板上即可实时看到触点分布与识别结果；在四个角落单指轻拍（默认需连续轻拍两下）可触发下方配置的“触发角”功能。例如：轻放食指与无名指，中指在中间轻敲一下。")
            }

            Section {
                Picker("按手指数筛选", selection: $selectedGroup) {
                    Text("全部").tag(TrackpadFingerGroup?.none)
                    ForEach(TrackpadFingerGroup.allCases) { group in
                        Text(group.title).tag(TrackpadFingerGroup?.some(group))
                    }
                }
                .pickerStyle(.segmented)

                if filteredBindingIDs.isEmpty {
                    Text("当前分类下还没有手势规则，点击下方“添加手势规则”创建。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 6)
                } else {
                    ForEach(filteredBindingIDs, id: \.self) { id in
                        if let idx = settings.value.bindings.firstIndex(where: { $0.id == id }) {
                            TrackpadBindingRow(
                                binding: $settings.value.bindings[idx],
                                isHighlighted: trackpad.highlightedBindingIDs.contains(id),
                                onRecordingChanged: { trackpad.isRecordingShortcut = $0 },
                                onDelete: {
                                    settings.value.bindings.removeAll { $0.id == id }
                                }
                            )
                        }
                    }
                }

                HStack {
                    Button {
                        showAddSheet = true
                    } label: {
                        Label("添加手势规则", systemImage: "plus")
                    }
                    Spacer()
                    Button("恢复推荐预设") {
                        settings.value.bindings = TrackpadBinding.defaultPresets()
                    }
                }
            } header: {
                Text("手势与系统组合键映射")
            }

            Section {
                Toggle("启用触发角", isOn: $settings.value.hotCornerEnabled)
                LabeledContent(String(format: "触发角感应区域 %.0f%%", settings.value.hotCornerSize * 100)) {
                    Slider(value: $settings.value.hotCornerSize, in: 0.06...0.16, step: 0.01)
                        .frame(width: 220)
                }
                .disabled(!settings.value.hotCornerEnabled)
                Toggle("轻拍两下才触发（更防误触）", isOn: $settings.value.hotCornerDoubleTapEnabled)
                    .disabled(!settings.value.hotCornerEnabled)
                ForEach(HotCorner.allCases) { corner in
                    HotCornerRow(
                        corner: corner,
                        action: Binding(
                            get: { settings.value.hotCorners[corner] },
                            set: { settings.value.hotCorners[corner] = $0 }
                        ),
                        isHighlighted: trackpad.highlightedHotCorner == corner
                    )
                    .disabled(!settings.value.hotCornerEnabled)
                }
            } header: {
                Text("触发角")
            } footer: {
                Text("在触摸板四角区域单指轻拍即可触发所选系统功能；感应区域越小越不易误触，打开“轻拍两下才触发”后需在同一角落连续轻拍两下才会执行。在设置页测试时仅高亮对应角落，不会实际执行。")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("触摸板手势")
        .onAppear {
            hasAccessibility = services.permissions.status(.accessibility) == .granted
            trackpad.isPreviewActive = true
        }
        .task {
            while !Task.isCancelled {
                hasAccessibility = services.permissions.status(.accessibility) == .granted
                try? await Task.sleep(for: .milliseconds(1500))
            }
        }
        .onDisappear {
            trackpad.isPreviewActive = false
            trackpad.isRecordingShortcut = false
        }
        .sheet(isPresented: $showAddSheet) {
            AddTrackpadBindingSheet(
                initialGroup: selectedGroup ?? .three,
                onRecordingChanged: { trackpad.isRecordingShortcut = $0 }
            ) { newBinding in
                settings.value.bindings.append(newBinding)
            }
        }
    }
}

// MARK: - Live Visualizer

private struct TrackpadVisualizerView: View {
    let trackpad: TrackpadGestureService

    private let fingerColors: [Color] = [.blue, .purple, .orange, .green, .pink]

    var body: some View {
        let touches = trackpad.liveTouches
        let lastGesture = trackpad.lastRecognizedGesture
        VStack(spacing: 10) {
            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
                        )

                    if touches.isEmpty {
                        VStack(spacing: 4) {
                            Image(systemName: "hand.point.up.left.and.text")
                                .font(.title2)
                                .foregroundStyle(.tertiary)
                            Text("在触控板上测试手势")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    ForEach(Array(touches.enumerated()), id: \.element.id) { index, pt in
                        let px = pt.x * geo.size.width
                        // MultitouchSupport y=0 在底部，SwiftUI y=0 在顶部
                        let py = (1.0 - pt.y) * geo.size.height
                        let color = fingerColors[index % fingerColors.count]
                        Circle()
                            .fill(color.opacity(0.32))
                            .overlay(Circle().strokeBorder(color, lineWidth: 2))
                            .frame(width: 28, height: 28)
                            .overlay(
                                Text("\(index + 1)")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(color)
                            )
                            .position(x: px, y: py)
                    }

                    // 四角触发区标识与命中高亮
                    ForEach(HotCorner.allCases) { corner in
                        HotCornerZoneView(
                            corner: corner,
                            isHighlighted: trackpad.highlightedHotCorner == corner
                        )
                        .position(hotCornerPosition(for: corner, in: geo.size))
                    }
                }
            }
            .frame(height: 148)

            HStack {
                Label("当前触点：\(touches.count) 指", systemImage: "hand.raised")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let lastGesture {
                    Label("最近识别：\(lastGesture.title)", systemImage: "sparkles")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                } else {
                    Text("最近识别：—")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func hotCornerPosition(for corner: HotCorner, in size: CGSize) -> CGPoint {
        let insetX: CGFloat = 8 + 27
        let insetY: CGFloat = 8 + 20
        switch corner {
        case .topLeft:
            return CGPoint(x: insetX, y: insetY)
        case .topRight:
            return CGPoint(x: size.width - insetX, y: insetY)
        case .bottomLeft:
            return CGPoint(x: insetX, y: size.height - insetY)
        case .bottomRight:
            return CGPoint(x: size.width - insetX, y: size.height - insetY)
        }
    }
}

// MARK: - Hot Corner Views

private func hotCornerSymbolName(_ corner: HotCorner) -> String {
    switch corner {
    case .topLeft: "arrow.up.left.square"
    case .topRight: "arrow.up.right.square"
    case .bottomLeft: "arrow.down.left.square"
    case .bottomRight: "arrow.down.right.square"
    }
}

private struct HotCornerZoneView: View {
    let corner: HotCorner
    let isHighlighted: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(isHighlighted ? Color.accentColor.opacity(0.28) : Color.primary.opacity(0.04))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        isHighlighted ? Color.accentColor : Color.primary.opacity(0.22),
                        style: StrokeStyle(lineWidth: isHighlighted ? 2 : 1.2, dash: isHighlighted ? [] : [4, 3])
                    )
            )
            .overlay(
                Image(systemName: hotCornerSymbolName(corner))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isHighlighted ? Color.accentColor : Color.secondary.opacity(0.55))
            )
            .frame(width: 54, height: 40)
            .animation(.easeOut(duration: 0.18), value: isHighlighted)
    }
}

private struct HotCornerRow: View {
    let corner: HotCorner
    @Binding var action: HotCornerAction
    let isHighlighted: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: hotCornerSymbolName(corner))
                .foregroundStyle(isHighlighted ? Color.accentColor : .secondary)
                .frame(width: 18)
            Text(corner.title)

            if isHighlighted {
                Label("已触发", systemImage: "bolt.fill")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.accentColor, in: Capsule())
                    .foregroundStyle(.white)
                    .transition(.scale.combined(with: .opacity))
            }

            Spacer()

            Picker("", selection: $action) {
                Text("无操作").tag(HotCornerAction.none)
                Section("系统功能") {
                    ForEach(HotCornerAction.systemActions) { item in
                        Text(item.title).tag(item)
                    }
                }
                Section("窗口管理") {
                    ForEach(HotCornerAction.windowActions) { item in
                        Text(item.title).tag(item)
                    }
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 200)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHighlighted ? Color.accentColor.opacity(0.16) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(isHighlighted ? Color.accentColor.opacity(0.85) : Color.clear, lineWidth: 1.5)
        )
        .animation(.easeOut(duration: 0.22), value: isHighlighted)
    }
}

// MARK: - Binding Row

private struct TrackpadBindingRow: View {
    @Binding var binding: TrackpadBinding
    let isHighlighted: Bool
    let onRecordingChanged: (Bool) -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Toggle("", isOn: $binding.enabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)

            HStack(spacing: 6) {
                Text(binding.gesture.fingerGroup.title)
                    .font(.caption2.weight(.medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Color.accentColor.opacity(0.14), in: Capsule())
                    .foregroundStyle(Color.accentColor)
                Picker("", selection: $binding.gesture) {
                    ForEach(TrackpadFingerGroup.allCases) { group in
                        Section(group.title) {
                            ForEach(TrackpadGesture.allCases.filter { $0.fingerGroup == group }) { g in
                                Text(g.title).tag(g)
                            }
                        }
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(maxWidth: 220, alignment: .leading)
            }

            if isHighlighted {
                Label("已触发", systemImage: "bolt.fill")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.accentColor, in: Capsule())
                    .foregroundStyle(.white)
                    .transition(.scale.combined(with: .opacity))
            }

            Spacer()

            SystemShortcutPresetPicker(combo: $binding.keyCombo)

            KeyComboRecorderButton(
                combo: $binding.keyCombo,
                onRecordingChanged: onRecordingChanged
            )

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("删除此规则")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHighlighted ? Color.accentColor.opacity(0.16) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(isHighlighted ? Color.accentColor.opacity(0.85) : Color.clear, lineWidth: 1.5)
        )
        .animation(.easeOut(duration: 0.22), value: isHighlighted)
    }
}

// MARK: - System Shortcut Preset Picker

private struct SystemShortcutPresetPicker: View {
    @Binding var combo: KeyComboBinding

    private var selectedPresetID: Binding<String> {
        Binding(
            get: { combo.matchedPreset?.id ?? "__custom__" },
            set: { newID in
                if let preset = SystemShortcutPreset.all.first(where: { $0.id == newID }) {
                    combo = preset.combo
                }
            }
        )
    }

    var body: some View {
        Picker("", selection: selectedPresetID) {
            if combo.matchedPreset == nil {
                Text("自定义快捷键").tag("__custom__")
                Divider()
            }
            ForEach(SystemShortcutCategory.allCases) { category in
                Section(category.title) {
                    ForEach(SystemShortcutPreset.all.filter { $0.category == category }) { preset in
                        Text("\(preset.title)  \(preset.combo.displayString)").tag(preset.id)
                    }
                }
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .frame(width: 150)
    }
}

// MARK: - Add Binding Sheet

private struct AddTrackpadBindingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var fingerGroup: TrackpadFingerGroup
    @State private var gesture: TrackpadGesture
    @State private var keyCombo = KeyComboBinding(keyCode: UInt16(kVK_ANSI_W), modifiers: .command)
    let onRecordingChanged: (Bool) -> Void
    let onAdd: (TrackpadBinding) -> Void

    init(
        initialGroup: TrackpadFingerGroup,
        onRecordingChanged: @escaping (Bool) -> Void,
        onAdd: @escaping (TrackpadBinding) -> Void
    ) {
        self._fingerGroup = State(initialValue: initialGroup)
        let first = TrackpadGesture.allCases.first { $0.fingerGroup == initialGroup } ?? .threeFingerTipTapMiddle
        self._gesture = State(initialValue: first)
        self.onRecordingChanged = onRecordingChanged
        self.onAdd = onAdd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("添加触摸板手势规则")
                .font(.title3.bold())

            Form {
                Picker("手指数", selection: $fingerGroup) {
                    ForEach(TrackpadFingerGroup.allCases) { g in
                        Text(g.title).tag(g)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: fingerGroup) { _, newGroup in
                    if gesture.fingerGroup != newGroup,
                       let first = TrackpadGesture.allCases.first(where: { $0.fingerGroup == newGroup })
                    {
                        gesture = first
                    }
                }

                Picker("手势动作", selection: $gesture) {
                    ForEach(TrackpadGesture.allCases.filter { $0.fingerGroup == fingerGroup }) { g in
                        Text(g.title).tag(g)
                    }
                }

                Text(gesture.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                LabeledContent("系统预设快捷键") {
                    SystemShortcutPresetPicker(combo: $keyCombo)
                }

                LabeledContent("触发的系统组合键") {
                    KeyComboRecorderButton(
                        combo: $keyCombo,
                        onRecordingChanged: onRecordingChanged
                    )
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("添加") {
                    onAdd(TrackpadBinding(gesture: gesture, keyCombo: keyCombo, enabled: true))
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 460)
    }
}

// MARK: - Local Key Combo Recorder (不注册为全局热键，专门录制目标输出组合键)

private struct KeyComboRecorderButton: View {
    @Binding var combo: KeyComboBinding
    let onRecordingChanged: (Bool) -> Void
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        Button {
            if isRecording {
                stopRecording()
            } else {
                startRecording()
            }
        } label: {
            Text(isRecording ? "按下组合键…" : combo.displayString)
                .font(.system(.callout, design: .rounded).weight(.medium))
                .frame(minWidth: 96)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isRecording ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.07))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isRecording ? Color.accentColor : Color.primary.opacity(0.16), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        stopRecording()
        isRecording = true
        onRecordingChanged(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Esc 取消录制（未按任何修饰键时）
            let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
            if event.keyCode == UInt16(kVK_Escape) && flags.isEmpty {
                stopRecording()
                return nil
            }
            var mods: ModifierSet = []
            if flags.contains(.command) { mods.insert(.command) }
            if flags.contains(.shift) { mods.insert(.shift) }
            if flags.contains(.option) { mods.insert(.option) }
            if flags.contains(.control) { mods.insert(.control) }
            combo = KeyComboBinding(keyCode: event.keyCode, modifiers: mods)
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if isRecording {
            isRecording = false
            onRecordingChanged(false)
        }
    }
}
