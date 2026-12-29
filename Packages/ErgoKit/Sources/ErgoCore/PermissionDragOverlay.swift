import AppKit
import CoreGraphics
import SwiftUI
import ErgoPluginKit

/// 可直接拖拽出 Ergo.app 文件 URL 的 AppKit 图标视图（用于拖入系统设置 TCC 列表）。
public final class DraggableAppIconNSView: NSView, NSDraggingSource {
    private let iconSize: CGFloat
    private let imageView = NSImageView()
    private var mouseDownPoint: NSPoint?

    public init(size: CGFloat = 44) {
        self.iconSize = size
        super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
        imageView.image = NSApp.applicationIconImage
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.frame = bounds
        imageView.autoresizingMask = [.width, .height]
        addSubview(imageView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public override var intrinsicContentSize: NSSize {
        NSSize(width: iconSize, height: iconSize)
    }

    public override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    public override func mouseDown(with event: NSEvent) {
        mouseDownPoint = convert(event.locationInWindow, from: nil)
        NSCursor.closedHand.push()
    }

    public override func mouseUp(with event: NSEvent) {
        mouseDownPoint = nil
        NSCursor.pop()
    }

    public override func mouseDragged(with event: NSEvent) {
        guard mouseDownPoint != nil else { return }
        mouseDownPoint = nil
        NSCursor.pop()

        let appURL = Bundle.main.bundleURL as NSURL
        let item = NSDraggingItem(pasteboardWriter: appURL)
        let img = NSApp.applicationIconImage ?? NSImage(size: bounds.size)
        item.setDraggingFrame(bounds, contents: img)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    public func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? [.copy, .link, .generic] : .copy
    }
}

/// SwiftUI 包装的可拖拽 Ergo.app 图标。
public struct DraggableAppIcon: NSViewRepresentable {
    public var size: CGFloat

    public init(size: CGFloat = 44) {
        self.size = size
    }

    public func makeNSView(context: Context) -> DraggableAppIconNSView {
        DraggableAppIconNSView(size: size)
    }

    public func updateNSView(_ nsView: DraggableAppIconNSView, context: Context) {}
}

/// 类似 Codex 的系统设置底部悬浮拖拽授权辅助窗口。
@MainActor
public final class PermissionDragHelperController: NSObject, NSWindowDelegate {
    private var panel: NSPanel?
    private var trackTask: Task<Void, Never>?
    private var state = OverlayState()
    private var userMovedManually = false
    private var hasSeenSystemSettings = false
    private var isUpdatingFrameProgrammatically = false
    private weak var permissionService: PermissionService?

    public override init() {
        super.init()
    }

    public func show(for permission: Permission, service: PermissionService) {
        guard permission.supportsDragGrant else { return }
        permissionService = service
        state.permission = permission
        state.isGranted = service.status(permission) == .granted
        userMovedManually = false
        hasSeenSystemSettings = false

        let panel = ensurePanel()
        positionNearSystemSettings(panel: panel, fallbackToScreenCenter: true)
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = 1
        }

        startTracking()
    }

    public func dismiss() {
        trackTask?.cancel()
        trackTask = nil
        panel?.orderOut(nil)
    }

    private func ensurePanel() -> NSPanel {
        if let panel { return panel }

        let root = PermissionDragOverlayView(
            state: state,
            onRevealInFinder: {
                NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
            },
            onRelaunch: {
                PermissionService.relaunch()
            },
            onClose: { [weak self] in
                self?.dismiss()
            }
        )
        let host = NSHostingView(rootView: root)
        let size = NSSize(width: 430, height: 86)

        let p = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.level = .floating
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.isMovableByWindowBackground = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.isReleasedWhenClosed = false
        p.delegate = self

        let glass = NSGlassEffectView()
        glass.cornerRadius = 16
        glass.contentView = host
        p.contentView = glass

        self.panel = p
        return p
    }

    private func startTracking() {
        trackTask?.cancel()
        trackTask = Task { [weak self] in
            var grantedTicks = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled, let self, let panel = self.panel, panel.isVisible else { break }

                if let service = self.permissionService {
                    let granted = service.status(self.state.permission) == .granted
                    if granted != self.state.isGranted {
                        self.state.isGranted = granted
                    }
                    if granted {
                        grantedTicks += 1
                        if self.state.permission != .inputMonitoring && grantedTicks >= 8 {
                            self.dismiss()
                            break
                        }
                    } else {
                        grantedTicks = 0
                    }
                }

                if let sysRect = Self.systemSettingsWindowRect() {
                    self.hasSeenSystemSettings = true
                    if !self.userMovedManually {
                        self.applyAnchoredFrame(panel: panel, systemSettingsRect: sysRect)
                    }
                } else if self.hasSeenSystemSettings {
                    // 系统设置已关闭，自动收起辅助浮窗
                    self.dismiss()
                    break
                }
            }
        }
    }

    public func windowDidMove(_ notification: Notification) {
        if !isUpdatingFrameProgrammatically {
            userMovedManually = true
        }
    }

    private func positionNearSystemSettings(panel: NSPanel, fallbackToScreenCenter: Bool) {
        if let sysRect = Self.systemSettingsWindowRect() {
            hasSeenSystemSettings = true
            applyAnchoredFrame(panel: panel, systemSettingsRect: sysRect)
        } else if fallbackToScreenCenter {
            let screen = NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }) ?? NSScreen.main
            let vf = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let size = panel.frame.size
            let origin = NSPoint(x: vf.midX - size.width / 2, y: vf.minY + 110)
            setPanelFrame(panel, NSRect(origin: origin, size: size))
        }
    }

    private func applyAnchoredFrame(panel: NSPanel, systemSettingsRect sysRect: NSRect) {
        let height: CGFloat = 86
        let sidebarWidth: CGFloat = sysRect.width >= 560 ? 215 : 0
        let detailWidth = sysRect.width - sidebarWidth
        let width = min(max(detailWidth - 28, 360), 460)
        let targetX = sysRect.minX + sidebarWidth + (detailWidth - width) / 2

        let screen = NSScreen.screens.first(where: { $0.frame.intersects(sysRect) }) ?? NSScreen.main
        let vf = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        // 优先紧贴系统设置窗口正下方；若屏幕底部空间不足，则停靠在系统设置底部留白区
        let belowY = sysRect.minY - height - 10
        let targetY = belowY >= vf.minY + 8 ? belowY : (sysRect.minY + 14)
        let clampedX = min(max(targetX, vf.minX + 8), vf.maxX - width - 8)
        let newFrame = NSRect(x: clampedX, y: targetY, width: width, height: height)

        if abs(panel.frame.origin.x - newFrame.origin.x) > 1
            || abs(panel.frame.origin.y - newFrame.origin.y) > 1
            || abs(panel.frame.width - newFrame.width) > 1
        {
            setPanelFrame(panel, newFrame)
        }
    }

    private func setPanelFrame(_ panel: NSPanel, _ frame: NSRect) {
        isUpdatingFrameProgrammatically = true
        panel.setFrame(frame, display: true)
        isUpdatingFrameProgrammatically = false
    }

    /// 查找“系统设置”主窗口在 AppKit 坐标系下的矩形。
    static func systemSettingsWindowRect() -> NSRect? {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences")
        guard let pid = apps.first?.processIdentifier else { return nil }
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        guard let primaryHeight = NSScreen.screens.first?.frame.maxY else { return nil }

        for info in list {
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t, ownerPID == pid else { continue }
            let layer = info[kCGWindowLayer as String] as? Int ?? -1
            guard layer == 0 else { continue }
            guard let dict = info[kCGWindowBounds as String] as? NSDictionary,
                  let cgRect = CGRect(dictionaryRepresentation: dict),
                  cgRect.width >= 300, cgRect.height >= 200
            else { continue }

            // CoreGraphics（左上原点）转换为 AppKit（左下原点）
            let appKitY = primaryHeight - cgRect.maxY
            return NSRect(x: cgRect.minX, y: appKitY, width: cgRect.width, height: cgRect.height)
        }
        return nil
    }
}

extension Permission {
    /// 是否支持通过拖入系统设置 TCC 列表进行授权。
    public var supportsDragGrant: Bool {
        switch self {
        case .accessibility, .inputMonitoring, .fullDiskAccess, .screenRecording:
            return true
        case .pasteboard:
            return false
        }
    }
}

@MainActor
@Observable
private final class OverlayState {
    var permission: Permission = .accessibility
    var isGranted: Bool = false
}

private struct PermissionDragOverlayView: View {
    let state: OverlayState
    let onRevealInFinder: () -> Void
    let onRelaunch: () -> Void
    let onClose: () -> Void
    @State private var arrowOffset: CGFloat = 0

    var body: some View {
        HStack(spacing: 14) {
            // 左侧：高亮的可拖拽 App 图标槽位
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.accentColor.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(
                                state.isGranted ? Color.green.opacity(0.7) : Color.accentColor.opacity(0.7),
                                style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])
                            )
                    )
                    .frame(width: 58, height: 58)

                DraggableAppIcon(size: 44)
                    .frame(width: 44, height: 44)
                    .frame(width: 58, height: 58)

                if !state.isGranted {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white, Color.accentColor)
                        .offset(x: 4, y: -4 + arrowOffset)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white, .green)
                        .offset(x: 4, y: -4)
                }
            }

            // 中间：引导文字
            VStack(alignment: .leading, spacing: 3) {
                if state.isGranted {
                    Text("「\(state.permission.title)」已授权")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.green)
                    if state.permission == .inputMonitoring {
                        Text("需重启 Ergo 使输入监控权限生效")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    } else {
                        Text("权限已生效，可以关闭此窗口")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("将 Ergo 图标拖入上方「\(state.permission.title)」列表")
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    Text("按住左侧图标直接向上拖进系统设置列表即可添加授权")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            // 右侧：快捷操作与关闭
            VStack(alignment: .trailing, spacing: 6) {
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("关闭辅助窗口")

                if state.isGranted && state.permission == .inputMonitoring {
                    Button("重启", action: onRelaunch)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.mini)
                } else {
                    Button(action: onRevealInFinder) {
                        Image(systemName: "folder")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("在访达中显示 Ergo.app")
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                arrowOffset = -4
            }
        }
    }
}
