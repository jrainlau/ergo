import AppKit
import ApplicationServices
import Carbon.HIToolbox
import Darwin
import Foundation
import KeyboardShortcuts
import OSLog
import ErgoPluginKit

public nonisolated enum WindowActionCategory: String, CaseIterable, Sendable {
    case halvesAndFull
    case quartersAndCenter
    case displays

    public var title: String {
        switch self {
        case .halvesAndFull: "基础分屏与全屏"
        case .quartersAndCenter: "四分之一与居中"
        case .displays: "多屏幕"
        }
    }
}

public nonisolated enum WindowAction: String, Codable, CaseIterable, Identifiable, Sendable {
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf
    case maximize
    case restore
    case center
    case almostMaximize
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
    case nextDisplay
    case previousDisplay

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .leftHalf: "左半屏"
        case .rightHalf: "右半屏"
        case .topHalf: "上半屏"
        case .bottomHalf: "下半屏"
        case .maximize: "铺满全屏"
        case .restore: "恢复原状"
        case .center: "居中"
        case .almostMaximize: "合理放大 (90%)"
        case .topLeft: "左上角"
        case .topRight: "右上角"
        case .bottomLeft: "左下角"
        case .bottomRight: "右下角"
        case .nextDisplay: "移至下一屏幕"
        case .previousDisplay: "移至上一屏幕"
        }
    }

    public var symbolName: String {
        switch self {
        case .leftHalf: "rectangle.lefthalf.filled"
        case .rightHalf: "rectangle.righthalf.filled"
        case .topHalf: "rectangle.tophalf.filled"
        case .bottomHalf: "rectangle.bottomhalf.filled"
        case .maximize: "rectangle.inset.filled"
        case .restore: "arrow.uturn.backward.square"
        case .center: "rectangle.center.inset.filled"
        case .almostMaximize: "macwindow"
        case .topLeft: "square.grid.2x2"
        case .topRight: "square.grid.2x2"
        case .bottomLeft: "square.grid.2x2"
        case .bottomRight: "square.grid.2x2"
        case .nextDisplay: "display.2"
        case .previousDisplay: "display.2"
        }
    }

    public var category: WindowActionCategory {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf, .maximize, .restore:
            return .halvesAndFull
        case .center, .almostMaximize, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return .quartersAndCenter
        case .nextDisplay, .previousDisplay:
            return .displays
        }
    }

    private static let cachedShortcutNames: [WindowAction: KeyboardShortcuts.Name] = {
        var map: [WindowAction: KeyboardShortcuts.Name] = [:]
        for action in WindowAction.allCases {
            map[action] = KeyboardShortcuts.Name("ergo.window.\(action.rawValue)", initial: action.defaultShortcut)
        }
        return map
    }()

    public var shortcutName: KeyboardShortcuts.Name {
        Self.cachedShortcutNames[self]!
    }

    public var defaultShortcut: KeyboardShortcuts.Shortcut? {
        switch self {
        case .leftHalf:
            return .init(.leftArrow, modifiers: [.control, .option])
        case .rightHalf:
            return .init(.rightArrow, modifiers: [.control, .option])
        case .topHalf:
            return .init(.upArrow, modifiers: [.control, .option])
        case .bottomHalf:
            return .init(.downArrow, modifiers: [.control, .option])
        case .maximize:
            return .init(.return, modifiers: [.control, .option])
        case .restore:
            return .init(.delete, modifiers: [.control, .option])
        case .center:
            return .init(.c, modifiers: [.control, .option])
        case .nextDisplay:
            return .init(.rightArrow, modifiers: [.control, .option, .command])
        case .previousDisplay:
            return .init(.leftArrow, modifiers: [.control, .option, .command])
        case .almostMaximize, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return nil
        }
    }
}

public nonisolated struct WindowManagerSettingsData: Codable, Equatable, Sendable {
    public var enabled: Bool = true
    public var gap: Double = 0
    public var showHUD: Bool = true

    public init() {}
}

public typealias WindowManagerSettings = SettingsBox<WindowManagerSettingsData>

/// 纯函数窗口布局计算器（Quartz/CG 左上原点坐标系），便于单元测试。
public nonisolated enum WindowLayoutCalculator {
    /// 将 AppKit（左下原点）矩形转换为 Quartz/AX（左上原点）矩形。
    public static func appKitToQuartz(_ rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        CGRect(
            x: rect.minX,
            y: primaryScreenHeight - rect.maxY,
            width: rect.width,
            height: rect.height
        )
    }

    /// 计算单个屏幕内的目标窗口矩形（Quartz 坐标系）。
    public static func targetFrame(
        for action: WindowAction,
        in visibleQuartz: CGRect,
        currentFrame: CGRect,
        gap: CGFloat = 0
    ) -> CGRect? {
        let g = max(0, gap)
        let inner = visibleQuartz.insetBy(dx: g, dy: g)
        guard inner.width > 0, inner.height > 0 else { return nil }

        let halfW = (inner.width - g) / 2
        let halfH = (inner.height - g) / 2

        switch action {
        case .leftHalf:
            return CGRect(x: inner.minX, y: inner.minY, width: halfW, height: inner.height)
        case .rightHalf:
            return CGRect(x: inner.minX + halfW + g, y: inner.minY, width: halfW, height: inner.height)
        case .topHalf:
            return CGRect(x: inner.minX, y: inner.minY, width: inner.width, height: halfH)
        case .bottomHalf:
            return CGRect(x: inner.minX, y: inner.minY + halfH + g, width: inner.width, height: halfH)
        case .maximize:
            return inner
        case .center:
            let w = min(currentFrame.width, inner.width)
            let h = min(currentFrame.height, inner.height)
            return CGRect(
                x: inner.midX - w / 2,
                y: inner.midY - h / 2,
                width: w,
                height: h
            )
        case .almostMaximize:
            let w = inner.width * 0.9
            let h = inner.height * 0.9
            return CGRect(
                x: inner.midX - w / 2,
                y: inner.midY - h / 2,
                width: w,
                height: h
            )
        case .topLeft:
            return CGRect(x: inner.minX, y: inner.minY, width: halfW, height: halfH)
        case .topRight:
            return CGRect(x: inner.minX + halfW + g, y: inner.minY, width: halfW, height: halfH)
        case .bottomLeft:
            return CGRect(x: inner.minX, y: inner.minY + halfH + g, width: halfW, height: halfH)
        case .bottomRight:
            return CGRect(x: inner.minX + halfW + g, y: inner.minY + halfH + g, width: halfW, height: halfH)
        case .restore, .nextDisplay, .previousDisplay:
            return nil
        }
    }

    /// 当应用存在最小窗口尺寸约束（实际尺寸大于目标矩形）时，保持应用实际能调整到的尺寸，
    /// 并按照动作方向让对应边缘紧贴屏幕可见区域边缘，避免窗口超出屏幕。
    public static func fittedFrame(
        desired: CGRect,
        action: WindowAction,
        actualSize: CGSize,
        in visibleQuartz: CGRect,
        gap: CGFloat = 0
    ) -> CGRect {
        let g = max(0, gap)
        let inner = visibleQuartz.insetBy(dx: g, dy: g)
        guard inner.width > 0, inner.height > 0 else { return desired }

        let w = max(desired.width, actualSize.width)
        let h = max(desired.height, actualSize.height)

        let baseX: CGFloat
        switch action {
        case .rightHalf, .topRight, .bottomRight:
            baseX = inner.maxX - w
        case .center, .almostMaximize:
            baseX = inner.midX - w / 2
        case .nextDisplay, .previousDisplay:
            baseX = desired.minX
        default:
            baseX = inner.minX
        }

        let baseY: CGFloat
        switch action {
        case .bottomHalf, .bottomLeft, .bottomRight:
            baseY = inner.maxY - h
        case .center, .almostMaximize:
            baseY = inner.midY - h / 2
        case .nextDisplay, .previousDisplay:
            baseY = desired.minY
        default:
            baseY = inner.minY
        }

        var x = baseX
        var y = baseY
        if w <= inner.width {
            x = min(max(baseX, inner.minX), inner.maxX - w)
        }
        if h <= inner.height {
            y = min(max(baseY, inner.minY), inner.maxY - h)
        }
        return CGRect(x: x, y: y, width: w, height: h)
    }

    /// 跨屏幕移动：按比例映射到目标屏幕的可见区域并做边界钳制。
    public static func moveToDisplay(
        currentFrame: CGRect,
        from sourceVisible: CGRect,
        to targetVisible: CGRect
    ) -> CGRect {
        let relX = sourceVisible.width > 0 ? (currentFrame.minX - sourceVisible.minX) / sourceVisible.width : 0
        let relY = sourceVisible.height > 0 ? (currentFrame.minY - sourceVisible.minY) / sourceVisible.height : 0
        let width = min(currentFrame.width, targetVisible.width)
        let height = min(currentFrame.height, targetVisible.height)
        var x = targetVisible.minX + relX * targetVisible.width
        var y = targetVisible.minY + relY * targetVisible.height
        x = min(max(x, targetVisible.minX), targetVisible.maxX - width)
        y = min(max(y, targetVisible.minY), targetVisible.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}

/// 基于 AXUIElement 的全局窗口管理服务。
@MainActor
public final class WindowManagerService {
    private struct WindowKey: Hashable {
        let pid: pid_t
        let windowNumber: CGWindowID
        let fallbackTitle: String
    }

    private struct SavedWindowState {
        var originalFrame: CGRect
        var lastAppliedFrame: CGRect
    }

    public let settings: WindowManagerSettings
    private let hud: any HUDPresenting
    private let log = Logger(subsystem: ErgoPaths.bundleID, category: "window-manager")
    private var savedFrames: [WindowKey: SavedWindowState] = [:]

    public init(settings: WindowManagerSettings, hud: any HUDPresenting) {
        self.settings = settings
        self.hud = hud
    }

    /// 根据当前开关状态同步所有窗口管理全局快捷键。
    public func syncHotkeys() {
        let enabled = settings.value.enabled
        for action in WindowAction.allCases {
            let name = action.shortcutName
            KeyboardShortcuts.removeHandler(for: name)
            if enabled {
                KeyboardShortcuts.enable(name)
                KeyboardShortcuts.onKeyDown(for: name) { [weak self] in
                    Task { @MainActor in
                        self?.perform(action)
                    }
                }
            } else {
                KeyboardShortcuts.disable(name)
            }
        }
    }

    public func resetShortcutsToDefaults() {
        for action in WindowAction.allCases {
            KeyboardShortcuts.reset(action.shortcutName)
        }
        syncHotkeys()
    }

    /// 对当前聚焦的前台窗口执行指定窗口管理动作。
    public func perform(_ action: WindowAction) {
        guard AXIsProcessTrusted() else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
            hud.show("需要“辅助功能”权限才能管理窗口", symbol: "lock.shield")
            return
        }

        guard let frontApp = NSWorkspace.shared.frontmostApplication else { return }
        let appElement = AXUIElementCreateApplication(frontApp.processIdentifier)

        guard let window = focusedWindow(of: appElement) else {
            log.debug("no focused window for \(frontApp.localizedName ?? "unknown")")
            return
        }

        // 若窗口处于 macOS 原生全屏状态，先退出原生全屏以免 AX 无法调整位置
        if isNativeFullScreen(window) {
            AXUIElementSetAttributeValue(window, "AXFullScreen" as CFString, kCFBooleanFalse)
        }

        guard let currentFrame = windowFrame(window) else { return }
        let key = makeWindowKey(pid: frontApp.processIdentifier, window: window)

        let screens = NSScreen.screens
        guard let primaryHeight = screens.first?.frame.maxY, !screens.isEmpty else { return }

        if action == .restore {
            guard let saved = savedFrames.removeValue(forKey: key) else {
                if settings.value.showHUD {
                    hud.show("没有可恢复的原始位置", symbol: action.symbolName)
                }
                return
            }
            applyFrame(saved.originalFrame, to: window, appElement: appElement)
            if settings.value.showHUD {
                hud.show(action.title, symbol: action.symbolName)
            }
            return
        }

        let screenRects = screens.map {
            WindowLayoutCalculator.appKitToQuartz($0.visibleFrame, primaryScreenHeight: primaryHeight)
        }
        let currentIndex = bestScreenIndex(for: currentFrame, in: screenRects)
        let currentVisible = screenRects[currentIndex]

        let target: CGRect?
        switch action {
        case .nextDisplay:
            guard screenRects.count > 1 else {
                if settings.value.showHUD { hud.show("当前仅有一个屏幕", symbol: action.symbolName) }
                return
            }
            let nextIndex = (currentIndex + 1) % screenRects.count
            target = WindowLayoutCalculator.moveToDisplay(
                currentFrame: currentFrame,
                from: currentVisible,
                to: screenRects[nextIndex]
            )
        case .previousDisplay:
            guard screenRects.count > 1 else {
                if settings.value.showHUD { hud.show("当前仅有一个屏幕", symbol: action.symbolName) }
                return
            }
            let prevIndex = (currentIndex - 1 + screenRects.count) % screenRects.count
            target = WindowLayoutCalculator.moveToDisplay(
                currentFrame: currentFrame,
                from: currentVisible,
                to: screenRects[prevIndex]
            )
        default:
            target = WindowLayoutCalculator.targetFrame(
                for: action,
                in: currentVisible,
                currentFrame: currentFrame,
                gap: CGFloat(settings.value.gap)
            )
        }

        guard let target else { return }

        // 记录首次操作前（或用户手动调整后）的原始位置，用于“恢复原状”
        if let existing = savedFrames[key] {
            if !framesClose(currentFrame, existing.lastAppliedFrame, tolerance: 16) {
                savedFrames[key] = SavedWindowState(originalFrame: currentFrame, lastAppliedFrame: target)
            } else {
                savedFrames[key]?.lastAppliedFrame = target
            }
        } else {
            savedFrames[key] = SavedWindowState(originalFrame: currentFrame, lastAppliedFrame: target)
        }

        let applied: CGRect
        if action == .nextDisplay || action == .previousDisplay {
            applyFrame(target, to: window, appElement: appElement)
            applied = target
        } else {
            applied = applyActionFrame(
                target,
                action: action,
                visible: currentVisible,
                gap: CGFloat(settings.value.gap),
                to: window,
                appElement: appElement
            )
        }
        savedFrames[key]?.lastAppliedFrame = applied

        if settings.value.showHUD {
            hud.show(action.title, symbol: action.symbolName)
        }
    }

    /// 应用目标矩形；若应用因最小尺寸约束无法缩到目标大小，则按动作方向贴边修正，避免窗口出界。
    private func applyActionFrame(
        _ target: CGRect,
        action: WindowAction,
        visible: CGRect,
        gap: CGFloat,
        to window: AXUIElement,
        appElement: AXUIElement
    ) -> CGRect {
        applyFrame(target, to: window, appElement: appElement)
        let actualSize = windowFrame(window)?.size ?? target.size
        let fitted = WindowLayoutCalculator.fittedFrame(
            desired: target,
            action: action,
            actualSize: actualSize,
            in: visible,
            gap: gap
        )
        if !framesClose(fitted, target, tolerance: 1) {
            applyFrame(fitted, to: window, appElement: appElement)
        }
        return fitted
    }

    // MARK: - AXUIElement Helpers

    private func focusedWindow(of appElement: AXUIElement) -> AXUIElement? {
        var value: CFTypeRef?
        if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value) == .success,
           let value
        {
            return (value as! AXUIElement)
        }
        if AXUIElementCopyAttributeValue(appElement, kAXMainWindowAttribute as CFString, &value) == .success,
           let value
        {
            return (value as! AXUIElement)
        }
        return nil
    }

    private func isNativeFullScreen(_ window: AXUIElement) -> Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, "AXFullScreen" as CFString, &value) == .success,
              let num = value as? NSNumber
        else { return false }
        return num.boolValue
    }

    private func windowFrame(_ window: AXUIElement) -> CGRect? {
        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let posVal = posRef, let sizeVal = sizeRef
        else { return nil }

        var origin = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(posVal as! AXValue, .cgPoint, &origin)
        AXValueGetValue(sizeVal as! AXValue, .cgSize, &size)
        return CGRect(origin: origin, size: size)
    }

    private func applyFrame(_ frame: CGRect, to window: AXUIElement, appElement: AXUIElement) {
        // Electron/Chromium 等应用在 AXEnhancedUserInterface 为 true 时会干扰窗口定位，操作期间临时关闭
        let enhancedAttr = "AXEnhancedUserInterface" as CFString
        var enhancedRef: CFTypeRef?
        let wasEnhanced = AXUIElementCopyAttributeValue(appElement, enhancedAttr, &enhancedRef) == .success
            && (enhancedRef as? NSNumber)?.boolValue == true
        if wasEnhanced {
            AXUIElementSetAttributeValue(appElement, enhancedAttr, kCFBooleanFalse)
        }

        var origin = frame.origin
        var size = frame.size
        // 先设置 Size -> Position -> Size，兼容跨屏幕及最小尺寸约束
        if let sizeVal = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeVal)
        }
        if let posVal = AXValueCreate(.cgPoint, &origin) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posVal)
        }
        if let sizeVal = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeVal)
        }

        if wasEnhanced {
            AXUIElementSetAttributeValue(appElement, enhancedAttr, kCFBooleanTrue)
        }
    }

    private func bestScreenIndex(for frame: CGRect, in screenRects: [CGRect]) -> Int {
        var bestIdx = 0
        var bestArea: CGFloat = -1
        for (i, rect) in screenRects.enumerated() {
            let intersection = frame.intersection(rect)
            let area = intersection.isNull ? 0 : intersection.width * intersection.height
            if area > bestArea {
                bestArea = area
                bestIdx = i
            }
        }
        return bestIdx
    }

    private func framesClose(_ a: CGRect, _ b: CGRect, tolerance: CGFloat) -> Bool {
        abs(a.minX - b.minX) <= tolerance
            && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance
            && abs(a.height - b.height) <= tolerance
    }

    private func makeWindowKey(pid: pid_t, window: AXUIElement) -> WindowKey {
        if let wid = Self.cgWindowID(for: window), wid != 0 {
            return WindowKey(pid: pid, windowNumber: wid, fallbackTitle: "")
        }
        var titleRef: CFTypeRef?
        let title: String
        if AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef) == .success,
           let s = titleRef as? String
        {
            title = s
        } else {
            title = ""
        }
        return WindowKey(pid: pid, windowNumber: 0, fallbackTitle: title)
    }

    private typealias AXUIElementGetWindowFn = @convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError
    private static let axGetWindowFn: AXUIElementGetWindowFn? = {
        guard let sym = dlsym(dlopen(nil, RTLD_LAZY), "_AXUIElementGetWindow") else { return nil }
        return unsafeBitCast(sym, to: AXUIElementGetWindowFn.self)
    }()

    private static func cgWindowID(for window: AXUIElement) -> CGWindowID? {
        guard let fn = axGetWindowFn else { return nil }
        var wid: CGWindowID = 0
        return fn(window, &wid) == .success ? wid : nil
    }
}
