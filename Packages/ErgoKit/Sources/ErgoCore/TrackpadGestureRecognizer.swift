import Carbon.HIToolbox
import Foundation
import ErgoPluginKit

public nonisolated enum TrackpadFingerGroup: Int, Codable, CaseIterable, Identifiable, Sendable {
    case one = 1
    case two = 2
    case three = 3
    case four = 4
    case five = 5

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .one: "单指"
        case .two: "双指"
        case .three: "三指"
        case .four: "四指"
        case .five: "五指"
        }
    }
}

public nonisolated enum TrackpadGesture: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    // 单指
    case oneFingerTapTopLeft
    case oneFingerTapTopMiddle
    case oneFingerTapTopRight
    case oneFingerTapBottomLeft
    case oneFingerTapBottomRight

    // 双指
    case twoFingerTap
    case twoFingerTipTapLeft
    case twoFingerTipTapRight

    // 三指
    case threeFingerTap
    case threeFingerTipTapMiddle
    case threeFingerTipTapLeft
    case threeFingerTipTapRight
    case threeFingerSwipeUp
    case threeFingerSwipeDown
    case threeFingerSwipeLeft
    case threeFingerSwipeRight

    // 四指
    case fourFingerTap
    case fourFingerTipTapLeft
    case fourFingerTipTapMiddle
    case fourFingerTipTapRight
    case fourFingerSwipeUp
    case fourFingerSwipeDown
    case fourFingerSwipeLeft
    case fourFingerSwipeRight

    // 五指
    case fiveFingerTap
    case fiveFingerTipTap
    case fiveFingerPinchIn
    case fiveFingerSpreadOut
    case fiveFingerSwipeLeft
    case fiveFingerSwipeRight

    public var id: String { rawValue }

    public var fingerGroup: TrackpadFingerGroup {
        switch self {
        case .oneFingerTapTopLeft, .oneFingerTapTopMiddle, .oneFingerTapTopRight,
             .oneFingerTapBottomLeft, .oneFingerTapBottomRight:
            return .one
        case .twoFingerTap, .twoFingerTipTapLeft, .twoFingerTipTapRight:
            return .two
        case .threeFingerTap, .threeFingerTipTapMiddle, .threeFingerTipTapLeft, .threeFingerTipTapRight,
             .threeFingerSwipeUp, .threeFingerSwipeDown, .threeFingerSwipeLeft, .threeFingerSwipeRight:
            return .three
        case .fourFingerTap, .fourFingerTipTapLeft, .fourFingerTipTapMiddle, .fourFingerTipTapRight,
             .fourFingerSwipeUp, .fourFingerSwipeDown, .fourFingerSwipeLeft, .fourFingerSwipeRight:
            return .four
        case .fiveFingerTap, .fiveFingerTipTap, .fiveFingerPinchIn, .fiveFingerSpreadOut,
             .fiveFingerSwipeLeft, .fiveFingerSwipeRight:
            return .five
        }
    }

    public var title: String {
        switch self {
        case .oneFingerTapTopLeft: "单指轻拍左上角"
        case .oneFingerTapTopMiddle: "单指轻拍顶部中央"
        case .oneFingerTapTopRight: "单指轻拍右上角"
        case .oneFingerTapBottomLeft: "单指轻拍左下角"
        case .oneFingerTapBottomRight: "单指轻拍右下角"
        case .twoFingerTap: "双指轻拍"
        case .twoFingerTipTapLeft: "固定右指，敲击左指"
        case .twoFingerTipTapRight: "固定左指，敲击右指"
        case .threeFingerTap: "三指轻拍"
        case .threeFingerTipTapMiddle: "固定食指与无名指，敲击中指"
        case .threeFingerTipTapLeft: "固定右两指，敲击最左指"
        case .threeFingerTipTapRight: "固定左两指，敲击最右指"
        case .threeFingerSwipeUp: "三指上滑"
        case .threeFingerSwipeDown: "三指下滑"
        case .threeFingerSwipeLeft: "三指左滑"
        case .threeFingerSwipeRight: "三指右滑"
        case .fourFingerTap: "四指轻拍"
        case .fourFingerTipTapLeft: "固定右三指，敲击最左指"
        case .fourFingerTipTapMiddle: "固定两侧手指，敲击中间指"
        case .fourFingerTipTapRight: "固定左三指，敲击最右指"
        case .fourFingerSwipeUp: "四指上滑"
        case .fourFingerSwipeDown: "四指下滑"
        case .fourFingerSwipeLeft: "四指左滑"
        case .fourFingerSwipeRight: "四指右滑"
        case .fiveFingerTap: "五指轻拍"
        case .fiveFingerTipTap: "固定四指，敲击第五指"
        case .fiveFingerPinchIn: "五指捏合"
        case .fiveFingerSpreadOut: "五指张开"
        case .fiveFingerSwipeLeft: "五指左滑"
        case .fiveFingerSwipeRight: "五指右滑"
        }
    }

    public var detail: String {
        switch self {
        case .oneFingerTapTopLeft: "在触摸板左上角区域单指轻拍"
        case .oneFingerTapTopMiddle: "在触摸板顶部居中区域单指轻拍"
        case .oneFingerTapTopRight: "在触摸板右上角区域单指轻拍"
        case .oneFingerTapBottomLeft: "在触摸板左下角区域单指轻拍"
        case .oneFingerTapBottomRight: "在触摸板右下角区域单指轻拍"
        case .twoFingerTap: "两根手指同时轻拍触摸板"
        case .twoFingerTipTapLeft: "右指按住不动，左指轻敲一下（TipTap Left）"
        case .twoFingerTipTapRight: "左指按住不动，右指轻敲一下（TipTap Right）"
        case .threeFingerTap: "三根手指同时轻拍触摸板"
        case .threeFingerTipTapMiddle: "食指与无名指轻放固定，中指在中间轻敲一下"
        case .threeFingerTipTapLeft: "右侧两指固定，左侧手指轻敲一下"
        case .threeFingerTipTapRight: "左侧两指固定，右侧手指轻敲一下"
        case .threeFingerSwipeUp: "三指并拢向上滑动"
        case .threeFingerSwipeDown: "三指并拢向下滑动"
        case .threeFingerSwipeLeft: "三指并拢向左滑动"
        case .threeFingerSwipeRight: "三指并拢向右滑动"
        case .fourFingerTap: "四根手指同时轻拍触摸板"
        case .fourFingerTipTapLeft: "右侧三指固定，最左指轻敲一下"
        case .fourFingerTipTapMiddle: "三指固定，在它们中间用第四指轻敲一下"
        case .fourFingerTipTapRight: "左侧三指固定，最右指轻敲一下"
        case .fourFingerSwipeUp: "四指并拢向上滑动"
        case .fourFingerSwipeDown: "四指并拢向下滑动"
        case .fourFingerSwipeLeft: "四指并拢向左滑动"
        case .fourFingerSwipeRight: "四指并拢向右滑动"
        case .fiveFingerTap: "五根手指同时轻拍触摸板"
        case .fiveFingerTipTap: "四指固定，第五指轻敲一下"
        case .fiveFingerPinchIn: "五指同时向中心收拢捏合"
        case .fiveFingerSpreadOut: "五指同时向外张开"
        case .fiveFingerSwipeLeft: "五指并拢向左滑动"
        case .fiveFingerSwipeRight: "五指并拢向右滑动"
        }
    }
}

/// 要合成并发送给前台应用的系统组合键。
public nonisolated struct KeyComboBinding: Codable, Equatable, Hashable, Sendable {
    public var keyCode: UInt16
    public var modifiers: ModifierSet

    public init(keyCode: UInt16, modifiers: ModifierSet) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public var displayString: String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        result += Self.keyLabel(for: keyCode)
        return result
    }

    public static func keyLabel(for code: UInt16) -> String {
        switch Int(code) {
        case kVK_ANSI_A: "A"
        case kVK_ANSI_B: "B"
        case kVK_ANSI_C: "C"
        case kVK_ANSI_D: "D"
        case kVK_ANSI_E: "E"
        case kVK_ANSI_F: "F"
        case kVK_ANSI_G: "G"
        case kVK_ANSI_H: "H"
        case kVK_ANSI_I: "I"
        case kVK_ANSI_J: "J"
        case kVK_ANSI_K: "K"
        case kVK_ANSI_L: "L"
        case kVK_ANSI_M: "M"
        case kVK_ANSI_N: "N"
        case kVK_ANSI_O: "O"
        case kVK_ANSI_P: "P"
        case kVK_ANSI_Q: "Q"
        case kVK_ANSI_R: "R"
        case kVK_ANSI_S: "S"
        case kVK_ANSI_T: "T"
        case kVK_ANSI_U: "U"
        case kVK_ANSI_V: "V"
        case kVK_ANSI_W: "W"
        case kVK_ANSI_X: "X"
        case kVK_ANSI_Y: "Y"
        case kVK_ANSI_Z: "Z"
        case kVK_ANSI_0: "0"
        case kVK_ANSI_1: "1"
        case kVK_ANSI_2: "2"
        case kVK_ANSI_3: "3"
        case kVK_ANSI_4: "4"
        case kVK_ANSI_5: "5"
        case kVK_ANSI_6: "6"
        case kVK_ANSI_7: "7"
        case kVK_ANSI_8: "8"
        case kVK_ANSI_9: "9"
        case kVK_ANSI_Minus: "-"
        case kVK_ANSI_Equal: "="
        case kVK_ANSI_LeftBracket: "["
        case kVK_ANSI_RightBracket: "]"
        case kVK_ANSI_Backslash: "\\"
        case kVK_ANSI_Semicolon: ";"
        case kVK_ANSI_Quote: "'"
        case kVK_ANSI_Comma: ","
        case kVK_ANSI_Period: "."
        case kVK_ANSI_Slash: "/"
        case kVK_ANSI_Grave: "`"
        case kVK_Return: "↩"
        case kVK_Tab: "⇥"
        case kVK_Space: "Space"
        case kVK_Delete: "⌫"
        case kVK_ForwardDelete: "⌦"
        case kVK_Escape: "⎋"
        case kVK_LeftArrow: "←"
        case kVK_RightArrow: "→"
        case kVK_UpArrow: "↑"
        case kVK_DownArrow: "↓"
        case kVK_Home: "↖"
        case kVK_End: "↘"
        case kVK_PageUp: "⇞"
        case kVK_PageDown: "⇟"
        case kVK_F1: "F1"
        case kVK_F2: "F2"
        case kVK_F3: "F3"
        case kVK_F4: "F4"
        case kVK_F5: "F5"
        case kVK_F6: "F6"
        case kVK_F7: "F7"
        case kVK_F8: "F8"
        case kVK_F9: "F9"
        case kVK_F10: "F10"
        case kVK_F11: "F11"
        case kVK_F12: "F12"
        default: "Key(\(code))"
        }
    }

    public var matchedPreset: SystemShortcutPreset? {
        SystemShortcutPreset.all.first { $0.combo == self }
    }
}

/// 针对 `⌘W`（关闭窗口 / 标签页）的智能关闭策略：
/// 浏览器继续发送 `⌘W` 关闭当前标签页，其他应用优先通过 Accessibility 点击窗口关闭按钮（AXCloseButton）关闭窗口。
public nonisolated enum SmartCloseResolver {
    private static let browserBundleIDs: Set<String> = [
        "com.apple.safari",
        "com.apple.safaritechnologypreview",
        "com.google.chrome",
        "com.google.chrome.beta",
        "com.google.chrome.dev",
        "com.google.chrome.canary",
        "com.google.chrome.for.testing",
        "org.chromium.chromium",
        "com.microsoft.edgemac",
        "com.microsoft.edgemac.beta",
        "com.microsoft.edgemac.dev",
        "com.microsoft.edgemac.canary",
        "company.thebrowser.browser",
        "company.thebrowser.dia",
        "org.mozilla.firefox",
        "org.mozilla.firefoxdeveloperedition",
        "org.mozilla.nightly",
        "app.zen-browser.zen",
        "io.gitlab.librewolf-community.librewolf",
        "net.waterfox.waterfox",
        "com.brave.browser",
        "com.brave.browser.beta",
        "com.brave.browser.nightly",
        "com.operasoftware.opera",
        "com.operasoftware.operagx",
        "com.operasoftware.operanext",
        "com.vivaldi.vivaldi",
        "com.kagi.kagimacos",
        "com.duckduckgo.macos.browser",
        "com.quark.desktop",
        "com.quark.browser",
        "com.tencent.qqbrowser",
        "ai.perplexity.comet",
        "com.openai.atlas",
    ]

    public static func isCloseShortcut(_ combo: KeyComboBinding) -> Bool {
        combo.keyCode == UInt16(kVK_ANSI_W) && combo.modifiers == .command
    }

    public static func isBrowser(bundleIdentifier: String?) -> Bool {
        guard let id = bundleIdentifier?.lowercased(), !id.isEmpty else { return false }
        return browserBundleIDs.contains(id)
    }

    public static func shouldCloseWindowViaAX(combo: KeyComboBinding, frontmostBundleID: String?) -> Bool {
        isCloseShortcut(combo) && !isBrowser(bundleIdentifier: frontmostBundleID)
    }
}

public nonisolated enum SystemShortcutCategory: String, CaseIterable, Identifiable, Sendable {
    case windowAndDesktop
    case tabsAndBrowser
    case editing
    case systemAndCapture

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .windowAndDesktop: "窗口与桌面"
        case .tabsAndBrowser: "标签页与浏览"
        case .editing: "编辑与通用"
        case .systemAndCapture: "系统与截图"
        }
    }
}

public nonisolated struct SystemShortcutPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let category: SystemShortcutCategory
    public let title: String
    public let combo: KeyComboBinding

    public init(id: String, category: SystemShortcutCategory, title: String, keyCode: Int, modifiers: ModifierSet) {
        self.id = id
        self.category = category
        self.title = title
        self.combo = KeyComboBinding(keyCode: UInt16(keyCode), modifiers: modifiers)
    }

    public static let all: [SystemShortcutPreset] = [
        // 窗口与桌面
        .init(id: "closeWindow", category: .windowAndDesktop, title: "关闭窗口 / 标签页", keyCode: kVK_ANSI_W, modifiers: .command),
        .init(id: "minimizeWindow", category: .windowAndDesktop, title: "最小化窗口", keyCode: kVK_ANSI_M, modifiers: .command),
        .init(id: "hideApp", category: .windowAndDesktop, title: "隐藏当前应用", keyCode: kVK_ANSI_H, modifiers: .command),
        .init(id: "quitApp", category: .windowAndDesktop, title: "退出应用", keyCode: kVK_ANSI_Q, modifiers: .command),
        .init(id: "toggleFullScreen", category: .windowAndDesktop, title: "进入 / 退出全屏", keyCode: kVK_ANSI_F, modifiers: [.control, .command]),
        .init(id: "switchApp", category: .windowAndDesktop, title: "切换应用", keyCode: kVK_Tab, modifiers: .command),
        .init(id: "missionControl", category: .windowAndDesktop, title: "调度中心", keyCode: kVK_UpArrow, modifiers: .control),
        .init(id: "appExpose", category: .windowAndDesktop, title: "应用程序窗口", keyCode: kVK_DownArrow, modifiers: .control),
        .init(id: "spaceLeft", category: .windowAndDesktop, title: "切换到左侧桌面", keyCode: kVK_LeftArrow, modifiers: .control),
        .init(id: "spaceRight", category: .windowAndDesktop, title: "切换到右侧桌面", keyCode: kVK_RightArrow, modifiers: .control),

        // 标签页与浏览
        .init(id: "newTab", category: .tabsAndBrowser, title: "新建标签页", keyCode: kVK_ANSI_T, modifiers: .command),
        .init(id: "reopenTab", category: .tabsAndBrowser, title: "重新打开关闭的标签页", keyCode: kVK_ANSI_T, modifiers: [.command, .shift]),
        .init(id: "nextTab", category: .tabsAndBrowser, title: "下一个标签页", keyCode: kVK_ANSI_RightBracket, modifiers: [.command, .shift]),
        .init(id: "prevTab", category: .tabsAndBrowser, title: "上一个标签页", keyCode: kVK_ANSI_LeftBracket, modifiers: [.command, .shift]),
        .init(id: "goBack", category: .tabsAndBrowser, title: "后退", keyCode: kVK_ANSI_LeftBracket, modifiers: .command),
        .init(id: "goForward", category: .tabsAndBrowser, title: "前进", keyCode: kVK_ANSI_RightBracket, modifiers: .command),
        .init(id: "reload", category: .tabsAndBrowser, title: "刷新页面", keyCode: kVK_ANSI_R, modifiers: .command),
        .init(id: "addressBar", category: .tabsAndBrowser, title: "聚焦地址栏", keyCode: kVK_ANSI_L, modifiers: .command),

        // 编辑与通用
        .init(id: "copy", category: .editing, title: "复制", keyCode: kVK_ANSI_C, modifiers: .command),
        .init(id: "paste", category: .editing, title: "粘贴", keyCode: kVK_ANSI_V, modifiers: .command),
        .init(id: "cut", category: .editing, title: "剪切", keyCode: kVK_ANSI_X, modifiers: .command),
        .init(id: "undo", category: .editing, title: "撤销", keyCode: kVK_ANSI_Z, modifiers: .command),
        .init(id: "redo", category: .editing, title: "重做", keyCode: kVK_ANSI_Z, modifiers: [.command, .shift]),
        .init(id: "find", category: .editing, title: "查找", keyCode: kVK_ANSI_F, modifiers: .command),
        .init(id: "selectAll", category: .editing, title: "全选", keyCode: kVK_ANSI_A, modifiers: .command),
        .init(id: "save", category: .editing, title: "保存", keyCode: kVK_ANSI_S, modifiers: .command),

        // 系统与截图
        .init(id: "captureArea", category: .systemAndCapture, title: "区域截图", keyCode: kVK_ANSI_4, modifiers: [.command, .shift]),
        .init(id: "captureScreen", category: .systemAndCapture, title: "全屏截图", keyCode: kVK_ANSI_3, modifiers: [.command, .shift]),
        .init(id: "capturePanel", category: .systemAndCapture, title: "截屏与录屏工具", keyCode: kVK_ANSI_5, modifiers: [.command, .shift]),
        .init(id: "lockScreen", category: .systemAndCapture, title: "锁定屏幕", keyCode: kVK_ANSI_Q, modifiers: [.control, .command]),
        .init(id: "spotlight", category: .systemAndCapture, title: "聚焦搜索", keyCode: kVK_Space, modifiers: .command),
        .init(id: "emojiPicker", category: .systemAndCapture, title: "表情与符号", keyCode: kVK_Space, modifiers: [.control, .command]),
    ]
}

public nonisolated struct TrackpadBinding: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var gesture: TrackpadGesture
    public var keyCombo: KeyComboBinding
    public var enabled: Bool
    public var note: String

    public init(
        id: UUID = UUID(),
        gesture: TrackpadGesture,
        keyCombo: KeyComboBinding,
        enabled: Bool = true,
        note: String = ""
    ) {
        self.id = id
        self.gesture = gesture
        self.keyCombo = keyCombo
        self.enabled = enabled
        self.note = note
    }

    public static func defaultPresets() -> [TrackpadBinding] {
        [
            TrackpadBinding(
                gesture: .threeFingerTipTapMiddle,
                keyCombo: KeyComboBinding(keyCode: UInt16(kVK_ANSI_W), modifiers: .command),
                enabled: true,
                note: "关闭当前标签页"
            ),
            TrackpadBinding(
                gesture: .twoFingerTipTapRight,
                keyCombo: KeyComboBinding(keyCode: UInt16(kVK_ANSI_RightBracket), modifiers: [.command, .shift]),
                enabled: true,
                note: "下一个标签页"
            ),
            TrackpadBinding(
                gesture: .twoFingerTipTapLeft,
                keyCombo: KeyComboBinding(keyCode: UInt16(kVK_ANSI_LeftBracket), modifiers: [.command, .shift]),
                enabled: true,
                note: "上一个标签页"
            ),
            TrackpadBinding(
                gesture: .fiveFingerPinchIn,
                keyCombo: KeyComboBinding(keyCode: UInt16(kVK_ANSI_M), modifiers: .command),
                enabled: true,
                note: "最小化窗口"
            ),
        ]
    }
}

public nonisolated enum HotCorner: String, Codable, CaseIterable, Identifiable, Sendable {
    case topLeft, topRight, bottomLeft, bottomRight

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .topLeft: "左上角"
        case .topRight: "右上角"
        case .bottomLeft: "左下角"
        case .bottomRight: "右下角"
        }
    }

    public var gesture: TrackpadGesture {
        switch self {
        case .topLeft: .oneFingerTapTopLeft
        case .topRight: .oneFingerTapTopRight
        case .bottomLeft: .oneFingerTapBottomLeft
        case .bottomRight: .oneFingerTapBottomRight
        }
    }
}

public extension TrackpadGesture {
    /// 若该手势对应触摸板四角之一，返回对应角。
    nonisolated var hotCorner: HotCorner? {
        switch self {
        case .oneFingerTapTopLeft: .topLeft
        case .oneFingerTapTopRight: .topRight
        case .oneFingerTapBottomLeft: .bottomLeft
        case .oneFingerTapBottomRight: .bottomRight
        default: nil
        }
    }
}

/// 触发角可配置的系统功能。
public nonisolated enum HotCornerAction: String, Codable, CaseIterable, Identifiable, Sendable {
    case none
    case missionControl
    case appExpose
    case showDesktop
    case lockScreen
    case lockAndDisplaySleep
    case screenSaver
    case screenshotArea
    case screenshotScreen
    case screenshotPanel
    case spotlight
    case nextSpace
    case previousSpace
    case windowLeftHalf
    case windowRightHalf
    case windowTopHalf
    case windowBottomHalf
    case windowMaximize
    case windowRestore
    case windowCenter

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .none: "无操作"
        case .missionControl: "调度中心"
        case .appExpose: "应用程序窗口 (Exposé)"
        case .showDesktop: "显示桌面"
        case .lockScreen: "锁定屏幕"
        case .lockAndDisplaySleep: "锁定并息屏"
        case .screenSaver: "启动屏幕保护程序"
        case .screenshotArea: "区域截图"
        case .screenshotScreen: "全屏截图"
        case .screenshotPanel: "截屏与录屏工具"
        case .spotlight: "聚焦搜索"
        case .nextSpace: "切换到下一个桌面"
        case .previousSpace: "切换到上一个桌面"
        case .windowLeftHalf: "窗口：左半屏"
        case .windowRightHalf: "窗口：右半屏"
        case .windowTopHalf: "窗口：上半屏"
        case .windowBottomHalf: "窗口：下半屏"
        case .windowMaximize: "窗口：铺满全屏"
        case .windowRestore: "窗口：恢复原状"
        case .windowCenter: "窗口：居中"
        }
    }

    public var windowAction: WindowAction? {
        switch self {
        case .windowLeftHalf: .leftHalf
        case .windowRightHalf: .rightHalf
        case .windowTopHalf: .topHalf
        case .windowBottomHalf: .bottomHalf
        case .windowMaximize: .maximize
        case .windowRestore: .restore
        case .windowCenter: .center
        default: nil
        }
    }

    public var keyCombo: KeyComboBinding? {
        switch self {
        case .missionControl:
            KeyComboBinding(keyCode: UInt16(kVK_UpArrow), modifiers: .control)
        case .appExpose:
            KeyComboBinding(keyCode: UInt16(kVK_DownArrow), modifiers: .control)
        case .showDesktop:
            KeyComboBinding(keyCode: UInt16(kVK_F11), modifiers: [])
        case .lockScreen:
            KeyComboBinding(keyCode: UInt16(kVK_ANSI_Q), modifiers: [.control, .command])
        case .screenshotArea:
            KeyComboBinding(keyCode: UInt16(kVK_ANSI_4), modifiers: [.command, .shift])
        case .screenshotScreen:
            KeyComboBinding(keyCode: UInt16(kVK_ANSI_3), modifiers: [.command, .shift])
        case .screenshotPanel:
            KeyComboBinding(keyCode: UInt16(kVK_ANSI_5), modifiers: [.command, .shift])
        case .spotlight:
            KeyComboBinding(keyCode: UInt16(kVK_Space), modifiers: .command)
        case .nextSpace:
            KeyComboBinding(keyCode: UInt16(kVK_RightArrow), modifiers: .control)
        case .previousSpace:
            KeyComboBinding(keyCode: UInt16(kVK_LeftArrow), modifiers: .control)
        default:
            nil
        }
    }

    public static var systemActions: [HotCornerAction] {
        allCases.filter { $0 != .none && !$0.isWindowAction }
    }

    public static var windowActions: [HotCornerAction] {
        allCases.filter(\.isWindowAction)
    }

    public var isWindowAction: Bool { windowAction != nil }
}

public nonisolated struct HotCornerConfig: Codable, Equatable, Sendable {
    public var topLeft: HotCornerAction = .none
    public var topRight: HotCornerAction = .none
    public var bottomLeft: HotCornerAction = .none
    public var bottomRight: HotCornerAction = .none

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        topLeft = try c.decodeIfPresent(HotCornerAction.self, forKey: .topLeft) ?? .none
        topRight = try c.decodeIfPresent(HotCornerAction.self, forKey: .topRight) ?? .none
        bottomLeft = try c.decodeIfPresent(HotCornerAction.self, forKey: .bottomLeft) ?? .none
        bottomRight = try c.decodeIfPresent(HotCornerAction.self, forKey: .bottomRight) ?? .none
    }

    public subscript(corner: HotCorner) -> HotCornerAction {
        get {
            switch corner {
            case .topLeft: topLeft
            case .topRight: topRight
            case .bottomLeft: bottomLeft
            case .bottomRight: bottomRight
            }
        }
        set {
            switch corner {
            case .topLeft: topLeft = newValue
            case .topRight: topRight = newValue
            case .bottomLeft: bottomLeft = newValue
            case .bottomRight: bottomRight = newValue
            }
        }
    }
}

public nonisolated struct TrackpadSettingsData: Codable, Equatable, Sendable {
    public var enabled: Bool = true
    public var showHUD: Bool = true
    public var swipeThreshold: Double = 0.14
    /// 触发 TipTap 前，固定手指需先于敲击手指稳定停留在触摸板上的最短时长（秒）。
    public var tipTapHoldDelay: Double = 0.16
    public var bindings: [TrackpadBinding] = TrackpadBinding.defaultPresets()
    public var hotCornerEnabled: Bool = true
    /// 触发角感应区大小：角落边长占触控板宽/高的比例（0.06–0.16）。
    public var hotCornerSize: Double = 0.10
    /// 触发角是否需要在同一角落连续轻拍两下才真正执行，用于抑制误触。
    public var hotCornerDoubleTapEnabled: Bool = true
    public var hotCorners: HotCornerConfig = HotCornerConfig()

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        showHUD = try c.decodeIfPresent(Bool.self, forKey: .showHUD) ?? true
        swipeThreshold = try c.decodeIfPresent(Double.self, forKey: .swipeThreshold) ?? 0.14
        tipTapHoldDelay = try c.decodeIfPresent(Double.self, forKey: .tipTapHoldDelay) ?? 0.16
        bindings = try c.decodeIfPresent([TrackpadBinding].self, forKey: .bindings) ?? TrackpadBinding.defaultPresets()
        hotCornerEnabled = try c.decodeIfPresent(Bool.self, forKey: .hotCornerEnabled) ?? true
        hotCornerSize = try c.decodeIfPresent(Double.self, forKey: .hotCornerSize) ?? 0.10
        hotCornerDoubleTapEnabled = try c.decodeIfPresent(Bool.self, forKey: .hotCornerDoubleTapEnabled) ?? true
        hotCorners = try c.decodeIfPresent(HotCornerConfig.self, forKey: .hotCorners) ?? HotCornerConfig()
    }
}

public typealias TrackpadSettings = SettingsBox<TrackpadSettingsData>

// MARK: - Touch Frame & Gesture Recognizer

public nonisolated struct TouchPoint: Equatable, Sendable {
    public var id: Int32
    /// 归一化坐标 0...1（左 -> 右）
    public var x: Double
    /// 归一化坐标 0...1（下 -> 上）
    public var y: Double
    public var size: Double

    public init(id: Int32, x: Double, y: Double, size: Double = 1.0) {
        self.id = id
        self.x = x
        self.y = y
        self.size = size
    }
}

public nonisolated struct TouchFrame: Equatable, Sendable {
    public var timestamp: Double
    public var touches: [TouchPoint]

    public init(timestamp: Double, touches: [TouchPoint]) {
        self.timestamp = timestamp
        self.touches = touches
    }
}

/// 纯值状态机驱动的 1-5 指多点触控手势识别器（支持多指轻拍、滑动、捏合/张开以及 TipTap 固定+敲击组合）。
public nonisolated final class TrackpadGestureRecognizer: @unchecked Sendable {
    private struct ActiveTouch {
        let id: Int32
        let downTime: Double
        let downX: Double
        let downY: Double
        var x: Double
        var y: Double
        var maxMovement: Double
        var participatedInTipTap: Bool
    }

    private struct PendingTipTap {
        let gesture: TrackpadGesture
        let heldIDs: Set<Int32>
        let readyAt: Double
    }

    public var swipeThreshold: Double = 0.14
    /// 触发角感应区大小（角落边长占触控板宽/高的比例）。
    public var cornerMargin: Double = 0.10
    /// 触发角单指轻拍的判定阈值，比普通单指轻拍更严格以减少误触。
    public var cornerTapMinDuration: Double = 0.045
    public var cornerTapMaxDuration: Double = 0.22
    public var cornerTapMaxMovement: Double = 0.025
    /// 触发角（单次触发模式）的独立冷却时间（秒）。
    public var cornerCooldown: Double = 0.5
    /// 触发角是否需要在同一角落连续轻拍两下。两次轻拍的间隔不得超过该时长（秒）。
    public var requireDoubleTap: Bool = false
    public var cornerDoubleTapWindow: Double = 0.6
    /// 轻拍/敲击的最短接触时长（秒），过滤极短暂的误碰与电容抖动。
    public var tapMinDuration: Double = 0.03
    public var tapMaxDuration: Double = 0.30
    public var tipTapMaxDuration: Double = 0.28
    /// 触发 TipTap 前，固定手指必须先于敲击手指稳定停留在触摸板上的最短时长（秒）。
    public var holdMinDuration: Double = 0.16
    /// TipTap 敲击手指抬起后，固定手指仍需保持静止的确认延时（秒），避免双指一前一后同时抬手误触。
    public var tipTapConfirmDelay: Double = 0.06
    /// 多指同步轻拍允许的最大落指/抬指时间差（秒）。
    public var simultaneousTapMaxLandingSpread: Double = 0.10
    public var simultaneousTapMaxLiftSpread: Double = 0.10
    public var tapMaxMovement: Double = 0.045
    public var holdMaxMovement: Double = 0.05
    public var pinchThreshold: Double = 0.075
    public var cooldown: Double = 0.25
    /// 两帧之间的时间间隔超过该阈值时，视为上一次触控已结束并重置状态机（防止休眠/设备异常导致状态卡死）。
    public var frameGapResetThreshold: Double = 0.35

    private var active: [Int32: ActiveTouch] = [:]
    private var sessionStartTime: Double = 0
    private var sessionLastDownTime: Double = 0
    private var sessionFirstLiftTime: Double?
    private var sessionPeakFingers: Int = 0
    private var sessionTriggered: Bool = false
    private var sessionMovedBeyondTap: Bool = false
    private var sessionMaxMovement: Double = 0
    private var sessionFirstTouchPos: (x: Double, y: Double)?
    private var sessionLastTouchPos: (x: Double, y: Double)?
    private var pendingTipTap: PendingTipTap?
    private var pendingCornerTap: (gesture: TrackpadGesture, timestamp: Double)?

    // 用于多指滑动 / 捏合基准
    private var multiFingerCount: Int = 0
    private var multiStartCentroid: (x: Double, y: Double)?
    private var multiStartSpread: Double = 0
    private var multiStartTime: Double = 0

    private var lastFireTime: Double = -10
    private var lastCornerFireTime: Double = -10
    private var lastFrameTimestamp: Double?

    /// 若当前有等待确认的 TipTap 手势，返回其确认截止时间戳（与 TouchFrame.timestamp 同源）。
    public var pendingTipTapDeadline: Double? { pendingTipTap?.readyAt }

    public init() {}

    public func reset() {
        active.removeAll()
        sessionStartTime = 0
        sessionLastDownTime = 0
        sessionFirstLiftTime = nil
        sessionPeakFingers = 0
        sessionTriggered = false
        sessionMovedBeyondTap = false
        sessionMaxMovement = 0
        sessionFirstTouchPos = nil
        sessionLastTouchPos = nil
        pendingTipTap = nil
        clearMultiTracking()
    }

    /// 当硬件在手指静止时暂未上报新帧，可在截止时间到达后主动推进待确认的 TipTap 手势。
    public func flushPending(at timestamp: Double) -> TrackpadGesture? {
        guard let pending = pendingTipTap else { return nil }
        guard timestamp >= pending.readyAt else { return nil }
        guard isPendingStillValid(pending) else {
            pendingTipTap = nil
            return nil
        }
        return emitIfAllowed(confirmPendingTipTap(pending), at: timestamp)
    }

    /// 输入一帧触控数据，若识别到手势则返回该手势。
    public func process(_ frame: TouchFrame) -> TrackpadGesture? {
        let t = frame.timestamp
        // 连续滑动时帧率约 60-125Hz；若出现明显时间断层，说明上一次触控已被系统截断
        if let last = lastFrameTimestamp, (t - last) > frameGapResetThreshold, !active.isEmpty {
            reset()
        }
        lastFrameTimestamp = t

        let incomingByID = Dictionary(uniqueKeysWithValues: frame.touches.map { ($0.id, $0) })
        let incomingIDs = Set(incomingByID.keys)
        let previousIDs = Set(active.keys)

        let addedIDs = incomingIDs.subtracting(previousIDs)
        let removedIDs = previousIDs.subtracting(incomingIDs)
        let stayingIDs = incomingIDs.intersection(previousIDs)

        if previousIDs.isEmpty && !incomingIDs.isEmpty {
            sessionStartTime = t
            sessionLastDownTime = t
            sessionFirstLiftTime = nil
            sessionPeakFingers = incomingIDs.count
            sessionTriggered = false
            sessionMovedBeyondTap = false
            sessionMaxMovement = 0
            sessionFirstTouchPos = frame.touches.first.map { ($0.x, $0.y) }
            sessionLastTouchPos = sessionFirstTouchPos
            pendingTipTap = nil
            if let pending = pendingCornerTap,
               t < pending.timestamp || t - pending.timestamp > cornerDoubleTapWindow
            {
                pendingCornerTap = nil
            }
        }
        if frame.touches.count == 1, let pt = frame.touches.first {
            sessionLastTouchPos = (pt.x, pt.y)
        }

        // 1. 更新持续接触的手指
        for id in stayingIDs {
            guard let pt = incomingByID[id], var state = active[id] else { continue }
            state.x = pt.x
            state.y = pt.y
            let dist = hypot(pt.x - state.downX, pt.y - state.downY)
            if dist > state.maxMovement { state.maxMovement = dist }
            if state.maxMovement > tapMaxMovement { sessionMovedBeyondTap = true }
            if state.maxMovement > sessionMaxMovement { sessionMaxMovement = state.maxMovement }
            active[id] = state
        }

        // 1.5 检查待确认的 TipTap：固定手指需在确认延时内保持不动且未抬起，也无新手指落下
        var recognized: TrackpadGesture?
        if let pending = pendingTipTap {
            if !removedIDs.isEmpty || !addedIDs.isEmpty || !isPendingStillValid(pending) {
                pendingTipTap = nil
            } else if t >= pending.readyAt {
                recognized = confirmPendingTipTap(pending)
            }
        }

        // 2. 处理抬起的手指 -> 优先检测 TipTap（固定手指 + 敲击手指）
        if !removedIDs.isEmpty {
            if sessionFirstLiftTime == nil {
                sessionFirstLiftTime = t
            }
            let lifted = removedIDs.compactMap { active.removeValue(forKey: $0) }
            if recognized == nil && pendingTipTap == nil && !active.isEmpty && lifted.count == 1, let tapped = lifted.first {
                if let tipTap = detectTipTap(tapped: tapped, held: Array(active.values), now: t) {
                    if tipTapConfirmDelay <= 0 {
                        recognized = tipTap
                        sessionTriggered = true
                        for id in active.keys {
                            active[id]?.participatedInTipTap = true
                        }
                        clearMultiTracking()
                    } else {
                        pendingTipTap = PendingTipTap(
                            gesture: tipTap,
                            heldIDs: Set(active.keys),
                            readyAt: t + tipTapConfirmDelay
                        )
                        clearMultiTracking()
                    }
                }
            }
        }

        // 3. 记录新落下的手指
        for id in addedIDs {
            guard let pt = incomingByID[id] else { continue }
            sessionLastDownTime = max(sessionLastDownTime, t)
            active[id] = ActiveTouch(
                id: id,
                downTime: t,
                downX: pt.x,
                downY: pt.y,
                x: pt.x,
                y: pt.y,
                maxMovement: 0,
                participatedInTipTap: false
            )
        }

        let currentCount = active.count
        if currentCount > sessionPeakFingers {
            sessionPeakFingers = currentCount
        }

        // 4. 若全部手指已抬起 -> 检测多指同步轻拍 / 单指角落轻拍
        if currentCount == 0 && !previousIDs.isEmpty {
            var candidate: TrackpadGesture?
            if recognized == nil, !sessionTriggered, !sessionMovedBeyondTap {
                let duration = t - sessionStartTime
                let landingSpread = sessionLastDownTime - sessionStartTime
                let liftSpread = t - (sessionFirstLiftTime ?? t)
                let syncValid = sessionPeakFingers <= 1
                    || (landingSpread <= simultaneousTapMaxLandingSpread && liftSpread <= simultaneousTapMaxLiftSpread)
                if duration >= tapMinDuration && duration <= tapMaxDuration && syncValid {
                    candidate = detectSimultaneousTap(peakFingers: sessionPeakFingers, firstPos: sessionFirstTouchPos)
                }
                if let gesture = candidate, gesture.hotCorner != nil {
                    let firstCorner = sessionFirstTouchPos.flatMap { hotCorner(for: $0) }
                    let lastCorner = sessionLastTouchPos.flatMap { hotCorner(for: $0) }
                    let isCleanCornerTap = duration >= cornerTapMinDuration
                        && duration <= cornerTapMaxDuration
                        && sessionMaxMovement <= cornerTapMaxMovement
                        && firstCorner == gesture.hotCorner
                        && lastCorner == gesture.hotCorner
                    if !isCleanCornerTap {
                        candidate = nil
                    }
                }
            }
            reset()
            if let candidate {
                if candidate.hotCorner != nil && requireDoubleTap {
                    if let pending = pendingCornerTap,
                       pending.gesture == candidate,
                       t >= pending.timestamp,
                       t - pending.timestamp <= cornerDoubleTapWindow
                    {
                        pendingCornerTap = nil
                        recognized = candidate
                    } else {
                        pendingCornerTap = (candidate, t)
                        recognized = nil
                    }
                } else {
                    pendingCornerTap = nil
                    recognized = candidate
                }
            } else {
                pendingCornerTap = nil
            }
            return emitIfAllowed(recognized, at: t)
        }

        // 5. 若仍有 3-5 指在触控板上 -> 检测多指滑动与五指捏合/张开
        if recognized == nil && pendingTipTap == nil && !sessionTriggered && currentCount >= 3 && currentCount <= 5 {
            if currentCount != multiFingerCount {
                multiFingerCount = currentCount
                multiStartTime = t
                let pts = Array(active.values)
                let c = centroid(of: pts)
                multiStartCentroid = c
                multiStartSpread = averageSpread(of: pts, centroid: c)
            } else if let startC = multiStartCentroid {
                let pts = Array(active.values)
                let curC = centroid(of: pts)
                let dx = curC.x - startC.x
                let dy = curC.y - startC.y

                // 优先检测五指捏合 / 张开
                if currentCount == 5 {
                    let curSpread = averageSpread(of: pts, centroid: curC)
                    let deltaSpread = curSpread - multiStartSpread
                    if deltaSpread <= -pinchThreshold {
                        recognized = .fiveFingerPinchIn
                        sessionTriggered = true
                    } else if deltaSpread >= pinchThreshold {
                        recognized = .fiveFingerSpreadOut
                        sessionTriggered = true
                    }
                }

                // 检测三/四/五指同向滑动
                if recognized == nil && (t - multiStartTime) <= 0.50 {
                    let dist = hypot(dx, dy)
                    if dist >= swipeThreshold && allFingersMovedCoherently(pts, dx: dx, dy: dy) {
                        recognized = swipeGesture(fingers: currentCount, dx: dx, dy: dy)
                        if recognized != nil {
                            sessionTriggered = true
                        }
                    }
                }
            }
        } else if currentCount < 3 {
            clearMultiTracking()
        }

        return emitIfAllowed(recognized, at: t)
    }

    private func isPendingStillValid(_ pending: PendingTipTap) -> Bool {
        guard active.count == pending.heldIDs.count else { return false }
        for id in pending.heldIDs {
            guard let touch = active[id], touch.maxMovement <= holdMaxMovement else { return false }
        }
        return true
    }

    private func confirmPendingTipTap(_ pending: PendingTipTap) -> TrackpadGesture {
        pendingTipTap = nil
        sessionTriggered = true
        for id in active.keys {
            active[id]?.participatedInTipTap = true
        }
        clearMultiTracking()
        return pending.gesture
    }

    private func emitIfAllowed(_ gesture: TrackpadGesture?, at timestamp: Double) -> TrackpadGesture? {
        guard let gesture else { return nil }
        if gesture.hotCorner != nil {
            guard timestamp - lastCornerFireTime >= cornerCooldown,
                  timestamp - lastFireTime >= cooldown
            else { return nil }
            lastCornerFireTime = timestamp
            lastFireTime = timestamp
            return gesture
        }
        guard timestamp - lastFireTime >= cooldown else { return nil }
        lastFireTime = timestamp
        return gesture
    }

    private func clearMultiTracking() {
        multiFingerCount = 0
        multiStartCentroid = nil
        multiStartSpread = 0
        multiStartTime = 0
    }

    private func detectTipTap(tapped: ActiveTouch, held: [ActiveTouch], now: Double) -> TrackpadGesture? {
        let tapDuration = now - tapped.downTime
        guard tapDuration >= tapMinDuration && tapDuration <= tipTapMaxDuration else { return nil }
        guard tapped.maxMovement <= tapMaxMovement else { return nil }

        // 所有剩余手指必须先于敲击手指稳定停留在触摸板上至少 holdMinDuration，且没有大幅移动
        let validHeld = held.filter { h in
            (tapped.downTime - h.downTime) >= holdMinDuration
                && h.maxMovement <= holdMaxMovement
        }
        guard validHeld.count == held.count, !validHeld.isEmpty else { return nil }

        let sortedHeld = validHeld.sorted { $0.x < $1.x }
        let minX = sortedHeld.first!.x
        let maxX = sortedHeld.last!.x
        let totalFingers = sortedHeld.count + 1

        switch totalFingers {
        case 2:
            return tapped.downX >= minX ? .twoFingerTipTapRight : .twoFingerTipTapLeft
        case 3:
            if tapped.downX > minX && tapped.downX < maxX {
                return .threeFingerTipTapMiddle
            } else if tapped.downX >= maxX {
                return .threeFingerTipTapRight
            } else {
                return .threeFingerTipTapLeft
            }
        case 4:
            if tapped.downX <= minX {
                return .fourFingerTipTapLeft
            } else if tapped.downX >= maxX {
                return .fourFingerTipTapRight
            } else {
                return .fourFingerTipTapMiddle
            }
        case 5:
            return .fiveFingerTipTap
        default:
            return nil
        }
    }

    private func hotCorner(for pos: (x: Double, y: Double)) -> HotCorner? {
        let margin = cornerMargin
        if pos.x <= margin && pos.y >= 1.0 - margin {
            return .topLeft
        }
        if pos.x >= 1.0 - margin && pos.y >= 1.0 - margin {
            return .topRight
        }
        if pos.x <= margin && pos.y <= margin {
            return .bottomLeft
        }
        if pos.x >= 1.0 - margin && pos.y <= margin {
            return .bottomRight
        }
        return nil
    }

    private func detectSimultaneousTap(peakFingers: Int, firstPos: (x: Double, y: Double)?) -> TrackpadGesture? {
        switch peakFingers {
        case 1:
            guard let pos = firstPos else { return nil }
            if let corner = hotCorner(for: pos) {
                return corner.gesture
            }
            if pos.x >= 0.35 && pos.x <= 0.65 && pos.y >= 0.88 {
                return .oneFingerTapTopMiddle
            }
            return nil
        case 2:
            return .twoFingerTap
        case 3:
            return .threeFingerTap
        case 4:
            return .fourFingerTap
        case 5:
            return .fiveFingerTap
        default:
            return nil
        }
    }

    private func swipeGesture(fingers: Int, dx: Double, dy: Double) -> TrackpadGesture? {
        let horizontal = abs(dx) >= abs(dy)
        switch fingers {
        case 3:
            if horizontal {
                return dx > 0 ? .threeFingerSwipeRight : .threeFingerSwipeLeft
            } else {
                return dy > 0 ? .threeFingerSwipeUp : .threeFingerSwipeDown
            }
        case 4:
            if horizontal {
                return dx > 0 ? .fourFingerSwipeRight : .fourFingerSwipeLeft
            } else {
                return dy > 0 ? .fourFingerSwipeUp : .fourFingerSwipeDown
            }
        case 5:
            guard horizontal else { return nil }
            return dx > 0 ? .fiveFingerSwipeRight : .fiveFingerSwipeLeft
        default:
            return nil
        }
    }

    private func allFingersMovedCoherently(_ pts: [ActiveTouch], dx: Double, dy: Double) -> Bool {
        let horizontal = abs(dx) >= abs(dy)
        let minComponent = swipeThreshold * 0.45
        for p in pts {
            if horizontal {
                let d = p.x - p.downX
                if dx > 0 && d < minComponent { return false }
                if dx < 0 && d > -minComponent { return false }
            } else {
                let d = p.y - p.downY
                if dy > 0 && d < minComponent { return false }
                if dy < 0 && d > -minComponent { return false }
            }
        }
        return true
    }

    private func centroid(of pts: [ActiveTouch]) -> (x: Double, y: Double) {
        let n = Double(max(pts.count, 1))
        let sx = pts.reduce(0.0) { $0 + $1.x }
        let sy = pts.reduce(0.0) { $0 + $1.y }
        return (sx / n, sy / n)
    }

    private func averageSpread(of pts: [ActiveTouch], centroid: (x: Double, y: Double)) -> Double {
        let n = Double(max(pts.count, 1))
        let total = pts.reduce(0.0) { $0 + hypot($1.x - centroid.x, $1.y - centroid.y) }
        return total / n
    }
}
