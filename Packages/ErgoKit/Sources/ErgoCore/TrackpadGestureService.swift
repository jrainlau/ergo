import AppKit
import ApplicationServices
import Carbon.HIToolbox
import CoreGraphics
import Darwin
import Foundation
import OSLog
import ErgoPluginKit

// MARK: - MultitouchSupport.framework Dynamic Bridge

private nonisolated struct MTPoint {
    var x: Float
    var y: Float
}

private nonisolated struct MTVector {
    var position: MTPoint
    var velocity: MTPoint
}

/// 64-bit macOS MultitouchSupport.framework 规范 96-byte 触控数据结构。
private nonisolated struct MTTouch {
    var frame: Int32
    var timestamp: Double
    var identifier: Int32
    var state: Int32
    var fingerID: Int32
    var handID: Int32
    var normalizedVector: MTVector
    var size: Float
    var unknown0: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var absoluteVector: MTVector
    var unknown1: Int32
    var unknown2: Int32
    var zDensity: Float
}

private typealias MTDeviceRef = UnsafeMutableRawPointer
private typealias MTContactCallback = @convention(c) (
    UnsafeMutableRawPointer?,
    UnsafeMutableRawPointer?,
    Int32,
    Double,
    Int32
) -> Int32

private enum MultitouchRuntime {
    typealias CreateListFn = @convention(c) () -> Unmanaged<CFArray>?
    typealias CreateDefaultFn = @convention(c) () -> MTDeviceRef?
    typealias RegisterCallbackFn = @convention(c) (MTDeviceRef, MTContactCallback) -> Void
    typealias UnregisterCallbackFn = @convention(c) (MTDeviceRef, MTContactCallback) -> Void
    typealias StartFn = @convention(c) (MTDeviceRef, Int32) -> Void
    typealias StopFn = @convention(c) (MTDeviceRef) -> Void
    typealias IsRunningFn = @convention(c) (MTDeviceRef) -> Bool

    nonisolated(unsafe) static let handle: UnsafeMutableRawPointer? = dlopen(
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
        RTLD_LAZY
    )

    static let createList: CreateListFn? = load("MTDeviceCreateList")
    static let createDefault: CreateDefaultFn? = load("MTDeviceCreateDefault")
    static let registerCallback: RegisterCallbackFn? = load("MTRegisterContactFrameCallback")
    static let unregisterCallback: UnregisterCallbackFn? = load("MTUnregisterContactFrameCallback")
    static let start: StartFn? = load("MTDeviceStart")
    static let stop: StopFn? = load("MTDeviceStop")
    static let isRunning: IsRunningFn? = load("MTDeviceIsRunning")

    static var isAvailable: Bool {
        handle != nil && registerCallback != nil && start != nil && stop != nil
    }

    private static func load<T>(_ symbol: String) -> T? {
        guard let handle, let sym = dlsym(handle, symbol) else { return nil }
        return unsafeBitCast(sym, to: T.self)
    }
}

/// 线程安全桥接 C 回调到当前活动的 MultitouchBridge 实例。
private nonisolated final class MultitouchCallbackRouter: @unchecked Sendable {
    static let shared = MultitouchCallbackRouter()
    private let lock = NSLock()
    private var handler: (@Sendable (TouchFrame) -> Void)?

    func setHandler(_ handler: (@Sendable (TouchFrame) -> Void)?) {
        lock.lock()
        self.handler = handler
        lock.unlock()
    }

    func emit(_ frame: TouchFrame) {
        lock.lock()
        let current = handler
        lock.unlock()
        current?(frame)
    }
}

private nonisolated let mtGlobalCallback: MTContactCallback = { _, rawTouchesPtr, count, timestamp, _ in
    var points: [TouchPoint] = []
    if let rawTouchesPtr, count > 0 {
        let touchesPtr = rawTouchesPtr.assumingMemoryBound(to: MTTouch.self)
        points.reserveCapacity(Int(count))
        for i in 0..<Int(count) {
            let touch = touchesPtr[i]
            // MultitouchSupport MTTouchState:
            // 0=NotTracking, 1=StartInRange, 2=HoverInRange,
            // 3=MakeTouch, 4=Touching, 5=BreakTouch, 6=LingerInRange, 7=OutOfRange
            if touch.state == 3 || touch.state == 4 {
                let x = Double(touch.normalizedVector.position.x)
                let y = Double(touch.normalizedVector.position.y)
                if x.isFinite && y.isFinite {
                    points.append(TouchPoint(
                        id: touch.identifier,
                        x: min(max(x, 0), 1),
                        y: min(max(y, 0), 1),
                        size: Double(max(touch.size, 0.2))
                    ))
                }
            }
        }
    }
    MultitouchCallbackRouter.shared.emit(TouchFrame(timestamp: timestamp, touches: points))
    return 0
}

private final class MultitouchDeviceMonitor {
    /// 持有 CFArray（或单设备）引用，避免 MTDeviceRef 在离开作用域后立即被释放导致回调失效。
    private var retainedList: CFArray?
    private var retainedDefaultDevice: AnyObject?
    private var devices: [MTDeviceRef] = []
    private(set) var isRunning = false
    private let log = Logger(subsystem: ErgoPaths.bundleID, category: "multitouch")

    var isSupported: Bool { MultitouchRuntime.isAvailable }
    var deviceCount: Int { devices.count }

    func start(onFrame: @escaping @Sendable (TouchFrame) -> Void) {
        stop()
        guard MultitouchRuntime.isAvailable else {
            log.warning("MultitouchSupport.framework unavailable on this machine")
            return
        }

        MultitouchCallbackRouter.shared.setHandler(onFrame)

        var found: [MTDeviceRef] = []
        if let listFn = MultitouchRuntime.createList, let cfArr = listFn()?.takeRetainedValue() {
            retainedList = cfArr
            let count = CFArrayGetCount(cfArr)
            for i in 0..<count {
                if let ptr = CFArrayGetValueAtIndex(cfArr, i) {
                    found.append(UnsafeMutableRawPointer(mutating: ptr))
                }
            }
        } else if let defaultFn = MultitouchRuntime.createDefault, let dev = defaultFn() {
            retainedDefaultDevice = Unmanaged<AnyObject>.fromOpaque(dev).takeRetainedValue()
            found.append(dev)
        }

        for dev in found {
            MultitouchRuntime.registerCallback?(dev, mtGlobalCallback)
            MultitouchRuntime.start?(dev, 0)
        }
        devices = found
        isRunning = !found.isEmpty
        log.info("multitouch monitor started on \(found.count) device(s)")
    }

    func stop() {
        for dev in devices {
            MultitouchRuntime.unregisterCallback?(dev, mtGlobalCallback)
            MultitouchRuntime.stop?(dev)
        }
        devices.removeAll()
        retainedList = nil
        retainedDefaultDevice = nil
        MultitouchCallbackRouter.shared.setHandler(nil)
        isRunning = false
    }

    /// 所有已注册的触控板设备是否仍处于运行状态。
    func areDevicesRunning() -> Bool {
        runningDeviceCount() > 0
    }

    /// 当前仍在运行的触控板数量（部分外接触控板休眠时，其余设备仍可正常工作）。
    func runningDeviceCount() -> Int {
        guard !devices.isEmpty else { return 0 }
        guard let isRunningFn = MultitouchRuntime.isRunning else { return devices.count }
        return devices.filter { isRunningFn($0) }.count
    }
}

// MARK: - Key Combo Synthesizer

public nonisolated enum KeyComboSynthesizer {
    public static func cgFlags(for modifiers: ModifierSet) -> CGEventFlags {
        var flags: CGEventFlags = []
        if modifiers.contains(.command) { flags.insert(.maskCommand) }
        if modifiers.contains(.shift) { flags.insert(.maskShift) }
        if modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if modifiers.contains(.control) { flags.insert(.maskControl) }
        return flags
    }

    public static func send(_ combo: KeyComboBinding) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let src = CGEventSource(stateID: .combinedSessionState)
        let flags = cgFlags(for: combo.modifiers)
        let code = CGKeyCode(combo.keyCode)
        guard let down = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true),
              let up = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)
        else { return false }
        down.flags = flags
        up.flags = flags
        down.post(tap: .cgSessionEventTap)
        up.post(tap: .cgSessionEventTap)
        return true
    }
}

/// 在 recognizerQueue 上串行管理待确认 TipTap 的超时推进，避免硬件静默时不触发。
private nonisolated final class PendingTipTapScheduler: @unchecked Sendable {
    private var workItem: DispatchWorkItem?

    func schedule(after delay: Double, on queue: DispatchQueue, action: @escaping @Sendable () -> Void) {
        workItem?.cancel()
        let item = DispatchWorkItem(block: action)
        workItem = item
        queue.asyncAfter(deadline: .now() + max(0, delay), execute: item)
    }

    func cancel() {
        workItem?.cancel()
        workItem = nil
    }
}

// MARK: - Trackpad Gesture Service

@MainActor
@Observable
public final class TrackpadGestureService {
    public let settings: TrackpadSettings
    private let hud: any HUDPresenting
    private let windowManager: WindowManagerService?
    private let monitor = MultitouchDeviceMonitor()
    private let recognizerQueue = DispatchQueue(label: "com.jrainlau.ergo.trackpad.recognizer", qos: .userInteractive)
    private let recognizer = TrackpadGestureRecognizer()
    private let pendingTipTapScheduler = PendingTipTapScheduler()
    private var wakeObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []
    private let log = Logger(subsystem: ErgoPaths.bundleID, category: "multitouch")

    public private(set) var liveTouches: [TouchPoint] = []
    public private(set) var lastRecognizedGesture: TrackpadGesture?
    public private(set) var lastRecognizedAt: Date?
    public private(set) var highlightedBindingIDs: Set<UUID> = []
    public private(set) var highlightedHotCorner: HotCorner?
    public private(set) var isMonitoring: Bool = false
    public private(set) var connectedDeviceCount: Int = 0
    public var isPreviewActive: Bool = false {
        didSet {
            if !isPreviewActive {
                highlightClearTask?.cancel()
                highlightedBindingIDs.removeAll()
                highlightedHotCorner = nil
            }
            syncMonitoring()
        }
    }
    /// 当用户正在设置页录制快捷键时暂停触发手势。
    public var isRecordingShortcut: Bool = false
    private var highlightClearTask: Task<Void, Never>?
    private var watchdogTask: Task<Void, Never>?
    private var lastFrameAt: Date?
    private var lastFrameHadTouches: Bool = false
    private var liveTouchOrder: [Int32] = []
    private var lastAutoRestartAt: Date = .distantPast
    private var lastRearmAt: Date = .distantPast
    private var wakeRestartTask: Task<Void, Never>?

    public var isHardwareSupported: Bool { monitor.isSupported }

    public init(settings: TrackpadSettings, hud: any HUDPresenting, windowManager: WindowManagerService? = nil) {
        self.settings = settings
        self.hud = hud
        self.windowManager = windowManager
        let center = NSWorkspace.shared.notificationCenter
        let names: [Notification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification,
        ]
        for name in names {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.scheduleWakeRestart()
                }
            }
            wakeObservers.append(token)
        }

        // 锁屏/解锁/屏幕休眠唤醒时也重新挂载触控板，避免回调在会话切换后静默失效
        let distributed = DistributedNotificationCenter.default()
        let distributedNames: [Notification.Name] = [
            Notification.Name("com.apple.screenIsLocked"),
            Notification.Name("com.apple.screenIsUnlocked"),
            Notification.Name("com.apple.screensaver.didstart"),
            Notification.Name("com.apple.screensaver.didstop"),
        ]
        for name in distributedNames {
            let token = distributed.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.scheduleWakeRestart()
                }
            }
            distributedObservers.append(token)
        }
    }

    public func syncMonitoring() {
        let threshold = settings.value.swipeThreshold
        let holdDelay = settings.value.tipTapHoldDelay
        let cornerMargin = min(max(settings.value.hotCornerSize, 0.04), 0.20)
        let requireDoubleTap = settings.value.hotCornerDoubleTapEnabled
        recognizerQueue.async { [recognizer] in
            recognizer.swipeThreshold = threshold
            recognizer.holdMinDuration = holdDelay
            recognizer.cornerMargin = cornerMargin
            recognizer.requireDoubleTap = requireDoubleTap
        }

        let shouldRun = settings.value.enabled || isPreviewActive
        if shouldRun {
            if !monitor.isRunning {
                startMonitor()
            }
            startWatchdog()
        } else {
            stop()
        }
    }

    public func restartIfNeeded() {
        guard settings.value.enabled || isPreviewActive else { return }
        startMonitor()
        startWatchdog()
    }

    public func stop() {
        watchdogTask?.cancel()
        watchdogTask = nil
        wakeRestartTask?.cancel()
        wakeRestartTask = nil
        let scheduler = pendingTipTapScheduler
        recognizerQueue.async {
            scheduler.cancel()
        }
        monitor.stop()
        isMonitoring = false
        connectedDeviceCount = 0
        liveTouches = []
        liveTouchOrder = []
        lastFrameAt = nil
        lastFrameHadTouches = false
    }

    /// 休眠唤醒后延迟重启，等待 HID/触控板服务就绪，并做防抖。
    private func scheduleWakeRestart() {
        guard settings.value.enabled || isPreviewActive else { return }
        wakeRestartTask?.cancel()
        wakeRestartTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1200))
            guard !Task.isCancelled, let self else { return }
            self.startMonitor()
            self.startWatchdog()
        }
    }

    private func startMonitor() {
        let recognizer = self.recognizer
        let queue = self.recognizerQueue
        let scheduler = self.pendingTipTapScheduler
        queue.async {
            scheduler.cancel()
            recognizer.reset()
        }
        lastFrameAt = nil
        lastFrameHadTouches = false
        lastRearmAt = Date()
        liveTouchOrder = []
        liveTouches = []

        monitor.start { [weak self] frame in
            queue.async { [weak self] in
                let gesture = recognizer.process(frame)
                if let deadline = recognizer.pendingTipTapDeadline {
                    let delay = max(0, deadline - frame.timestamp)
                    scheduler.schedule(after: delay, on: queue) { [weak self] in
                        if let flushed = recognizer.flushPending(at: deadline) {
                            Task { @MainActor [weak self] in
                                self?.handleRecognized(flushed)
                            }
                        }
                    }
                } else {
                    scheduler.cancel()
                }
                let touches = frame.touches
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.lastFrameAt = Date()
                    self.lastFrameHadTouches = !touches.isEmpty
                    if self.isPreviewActive {
                        self.updateLiveTouches(touches)
                    }
                    if let gesture {
                        self.handleRecognized(gesture)
                    }
                }
            }
        }
        isMonitoring = monitor.isRunning
        connectedDeviceCount = monitor.deviceCount
    }

    /// 按落指先后顺序维护触点编号：第一个落下的手指始终为 1，新落下的手指依次递增。
    private func updateLiveTouches(_ touches: [TouchPoint]) {
        let ids = touches.map(\.id)
        let idSet = Set(ids)
        liveTouchOrder.removeAll { !idSet.contains($0) }
        for id in ids where !liveTouchOrder.contains(id) {
            liveTouchOrder.append(id)
        }
        let orderIndex = Dictionary(uniqueKeysWithValues: liveTouchOrder.enumerated().map { ($1, $0) })
        liveTouches = touches.sorted {
            (orderIndex[$0.id] ?? Int.max) < (orderIndex[$1.id] ?? Int.max)
        }
    }

    /// 心跳看门狗：避免在手指静止（MultitouchSupport 会暂停上报帧）时误重启，
    /// 同时覆盖设备失效、休眠唤醒、空闲回调静默死亡等场景。
    private func startWatchdog() {
        watchdogTask?.cancel()
        watchdogTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { break }
                let shouldRun = self.settings.value.enabled || self.isPreviewActive
                guard shouldRun else { break }

                let now = Date()
                let devicesHealthy = self.monitor.deviceCount > 0 && self.monitor.areDevicesRunning()

                // 手指静止时硬件会静默不发帧，属于正常现象；
                // 但若仍处于“有触点”状态超过 60 秒则视为异常，需要重建连接
                let activeSilence: TimeInterval = {
                    guard self.lastFrameHadTouches, let last = self.lastFrameAt else { return 0 }
                    return now.timeIntervalSince(last)
                }()

                // 完全空闲时若长时间（5 分钟）没有收到任何帧，做一次静默重新挂载作为兜底
                let sinceLastActivity = now.timeIntervalSince(self.lastFrameAt ?? self.lastRearmAt)

                if !devicesHealthy, now.timeIntervalSince(self.lastAutoRestartAt) >= 5.0 {
                    self.lastAutoRestartAt = now
                    self.log.error("trackpad watchdog restart: no running devices")
                    self.startMonitor()
                } else if activeSilence > 60, now.timeIntervalSince(self.lastAutoRestartAt) >= 5.0 {
                    self.lastAutoRestartAt = now
                    self.log.error("trackpad watchdog restart: touches stalled \(Int(activeSilence), privacy: .public)s")
                    self.startMonitor()
                } else if devicesHealthy, sinceLastActivity > 300, now.timeIntervalSince(self.lastAutoRestartAt) >= 5.0 {
                    self.lastAutoRestartAt = now
                    self.log.error("trackpad watchdog restart: idle re-arm")
                    self.startMonitor()
                }
            }
        }
    }

    private func handleRecognized(_ gesture: TrackpadGesture) {
        lastRecognizedGesture = gesture
        lastRecognizedAt = Date()

        guard !isRecordingShortcut else { return }

        // 触摸板四角轻拍优先作为“触发角”处理
        if settings.value.hotCornerEnabled, let corner = gesture.hotCorner {
            let cornerAction = settings.value.hotCorners[corner]
            if cornerAction != .none {
                handleHotCorner(corner, action: cornerAction)
                return
            }
        }

        let matched = settings.value.bindings.filter { $0.enabled && $0.gesture == gesture }
        guard !matched.isEmpty else { return }

        // 在设置页测试时，只高亮对应规则行，不实际触发系统组合键
        if isPreviewActive && NSApp.isActive {
            flashBindings(matched.map(\.id))
            return
        }

        guard settings.value.enabled else { return }

        guard AXIsProcessTrusted() else {
            hud.show("需要“辅助功能”权限才能触发触摸板组合键", symbol: "lock.shield")
            return
        }

        for binding in matched {
            triggerBinding(binding)
        }
    }

    private func triggerBinding(_ binding: TrackpadBinding) {
        let frontApp = NSWorkspace.shared.frontmostApplication
        if SmartCloseResolver.shouldCloseWindowViaAX(
            combo: binding.keyCombo,
            frontmostBundleID: frontApp?.bundleIdentifier
        ) {
            if let pid = frontApp?.processIdentifier, closeFocusedWindowViaAX(pid: pid) {
                return
            }
        }
        _ = KeyComboSynthesizer.send(binding.keyCombo)
    }

    private func closeFocusedWindowViaAX(pid: pid_t) -> Bool {
        let appElement = AXUIElementCreateApplication(pid)
        var winRef: CFTypeRef?
        let window: AXUIElement?
        if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &winRef) == .success,
           let winRef
        {
            window = (winRef as! AXUIElement)
        } else if AXUIElementCopyAttributeValue(appElement, kAXMainWindowAttribute as CFString, &winRef) == .success,
                  let winRef
        {
            window = (winRef as! AXUIElement)
        } else {
            window = nil
        }
        guard let window else { return false }

        var btnRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXCloseButtonAttribute as CFString, &btnRef) == .success,
              let btnRef
        else { return false }
        let closeButton = btnRef as! AXUIElement

        var enabledRef: CFTypeRef?
        if AXUIElementCopyAttributeValue(closeButton, kAXEnabledAttribute as CFString, &enabledRef) == .success,
           let enabled = enabledRef as? NSNumber,
           !enabled.boolValue
        {
            return false
        }

        return AXUIElementPerformAction(closeButton, kAXPressAction as CFString) == .success
    }

    private func handleHotCorner(_ corner: HotCorner, action: HotCornerAction) {
        if isPreviewActive && NSApp.isActive {
            flashHotCorner(corner)
            return
        }
        executeHotCornerAction(action)
    }

    private func executeHotCornerAction(_ action: HotCornerAction) {
        if let windowAction = action.windowAction {
            windowManager?.perform(windowAction)
            return
        }
        if action == .lockAndDisplaySleep {
            guard AXIsProcessTrusted() else {
                hud.show("需要“辅助功能”权限才能触发系统功能", symbol: "lock.shield")
                return
            }
            // 先发送系统锁屏快捷键锁定屏幕，等锁屏生效后立即关闭显示器
            _ = KeyComboSynthesizer.send(
                KeyComboBinding(keyCode: UInt16(kVK_ANSI_Q), modifiers: [.control, .command])
            )
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                Self.putDisplayToSleep()
            }
            return
        }
        if let combo = action.keyCombo {
            guard AXIsProcessTrusted() else {
                hud.show("需要“辅助功能”权限才能触发系统功能", symbol: "lock.shield")
                return
            }
            _ = KeyComboSynthesizer.send(combo)
            return
        }
        if action == .screenSaver {
            let url = URL(fileURLWithPath: "/System/Library/CoreServices/ScreenSaverEngine.app")
            NSWorkspace.shared.open(url)
        }
    }

    /// 立即关闭显示器（不进入系统睡眠，后台任务继续运行）。
    public static func putDisplayToSleep() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["displaysleepnow"]
        try? process.run()
    }

    private func flashHotCorner(_ corner: HotCorner) {
        highlightClearTask?.cancel()
        highlightedBindingIDs.removeAll()
        highlightedHotCorner = corner
        highlightClearTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled, let self else { return }
            self.highlightedHotCorner = nil
        }
    }

    private func flashBindings(_ ids: [UUID]) {
        highlightClearTask?.cancel()
        highlightedHotCorner = nil
        highlightedBindingIDs = Set(ids)
        highlightClearTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled, let self else { return }
            self.highlightedBindingIDs.removeAll()
        }
    }
}
