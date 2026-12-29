import AppKit
import ErgoCore
import ErgoLauncher
import ErgoPluginKit
import ErgoSettings
import OSLog

@MainActor
public enum ErgoApplication {
    private static var delegate: AppDelegate?

    public static func run() {
        let app = NSApplication.shared
        let d = AppDelegate()
        delegate = d
        app.delegate = d
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var services: CoreServices!
    private var host: PluginHost!
    private var launcher: LauncherWindowController!
    private var hotkeys: HotkeyService!
    private var statusItem: StatusItemController!
    private var updater: UpdateService!
    private var settingsController: SettingsWindowController!
    private var onboarding: OnboardingWindowController?
    private var lastDoubleTapInterval: Double = -1
    private let log = Logger(subsystem: ErgoPaths.bundleID, category: "app")

    func applicationDidFinishLaunching(_ notification: Notification) {
        services = CoreServices()
        NSApp.mainMenu = MainMenuBuilder.build(openSettings: #selector(openSettings), target: self)

        host = PluginHost(types: PluginCatalog.all, services: services)
        launcher = LauncherWindowController(host: host, services: services)
        launcher.onOpenSettings = { [weak self] in self?.openSettings() }

        settingsController = SettingsWindowController(host: host, services: services)
        settingsController.onResetPlacement = { [weak self] in self?.launcher.resetPlacement() }

        services.launcher.onOpenSettings = { [weak self] id, management in
            self?.launcher.hide()
            self?.settingsController.show(page: .plugin(id), openManagement: management)
        }

        hotkeys = HotkeyService(host: host, settings: services.appSettings)
        hotkeys.registerMain { [weak self] in self?.launcher.toggle() }
        host.onChange = { [weak self] in self?.hotkeys.syncPluginHotkeys() }

        statusItem = StatusItemController(host: host, services: services)
        statusItem.onOpenLauncher = { [weak self] in self?.launcher.show(scope: nil, query: nil) }
        statusItem.onOpenSettings = { [weak self] in self?.openSettings() }
        statusItem.onCheckUpdates = { [weak self] in self?.updater.checkNow() }
        statusItem.onOpenScope = { [weak self] id in self?.launcher.show(scope: id, query: nil) }
        launcher.model.contextMenuProvider = { [weak self] in self?.statusItem.buildMenu() ?? NSMenu() }

        updater = UpdateService(services: services)
        updater.start()

        applySettings()
        services.windowManager.syncHotkeys()
        services.trackpad.syncMonitoring()
        observeContinuously(
            track: { [weak self] in _ = self?.services.appSettings.value },
            perform: { [weak self] in self?.applySettings() }
        )
        observeContinuously(
            track: { [weak self] in _ = self?.services.windowManagerSettings.value },
            perform: { [weak self] in self?.services.windowManager.syncHotkeys() }
        )
        observeContinuously(
            track: { [weak self] in _ = self?.services.trackpadSettings.value },
            perform: { [weak self] in self?.services.trackpad.syncMonitoring() }
        )

        #if DEBUG
        installDebugHook()
        #endif

        Task {
            await host.startAll()
            log.info("plugins started: \(self.host.activeRegistrations.count)/\(self.host.registrations.count)")
        }

        if !services.appSettings.value.hasCompletedOnboarding {
            onboarding = OnboardingWindowController(host: host, services: services)
            onboarding?.show()
        }
    }

    #if DEBUG
    /// 仅调试构建：通过分布式通知驱动启动器，便于自动化验证。
    /// userInfo: action = show|hide|query|key|settings, scope, query, key
    private func installDebugHook() {
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.jrainlau.ergo.debug"), object: nil, queue: .main
        ) { [weak self] note in
            let info = note.userInfo ?? [:]
            let action = info["action"] as? String
            let scopeName = info["scope"] as? String
            let queryText = info["query"] as? String
            let keyName = (info["key"] as? String) ?? ""
            let cmd = (info["mods"] as? String) == "cmd"
            MainActor.assumeIsolated {
                guard let self else { return }
                switch action {
                case "show":
                    self.launcher.show(scope: scopeName.map { PluginID($0) }, query: queryText)
                case "hide": self.launcher.hide()
                case "query": self.launcher.model.query = queryText ?? ""
                case "settings":
                    if let scopeName { self.settingsController.show(page: .plugin(PluginID(scopeName)), openManagement: cmd) } else { self.settingsController.show() }
                case "text":
                    if let w = NSApp.windows.first(where: { $0 is NSPanel && $0.isVisible }), let tv = w.firstResponder as? NSTextView {
                        tv.insertText(queryText ?? "", replacementRange: tv.selectedRange())
                    }
                case "realkey":
                    if let w = NSApp.windows.first(where: { $0 is NSPanel && $0.isVisible }) {
                        let code: UInt16 = keyName == "esc" ? 53 : 36
                        let chars = keyName == "esc" ? "\u{1B}" : "\r"
                        let mods: NSEvent.ModifierFlags = cmd ? .command : []
                        for type in [NSEvent.EventType.keyDown, .keyUp] {
                            if let ev = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: mods, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, characters: chars, charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code) {
                                NSApp.sendEvent(ev)
                            }
                        }
                    }
                case "key":
                    let name = keyName
                    let mods: ModifierSet = cmd ? .command : []
                    let key: LauncherKey? = switch name {
                    case "enter": .enter
                    case "down": .down
                    case "up": .up
                    case "esc": .escape
                    case "left": .left
                    case "right": .right
                    default: name.first.map { .character($0) }
                    }
                    if let key { _ = self.launcher.model.handle(KeyStroke(key: key, modifiers: mods)) }
                default: break
                }
            }
        }
    }
    #endif

    private func applySettings() {
        let s = services.appSettings.value
        switch s.appearance {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
        statusItem.setVisible(s.showMenuBarIcon)
        if lastDoubleTapInterval != s.doubleTapInterval {
            lastDoubleTapInterval = s.doubleTapInterval
            hotkeys.syncPluginHotkeys()
        }
    }

    @objc func openSettings() {
        launcher.hide()
        // 状态栏菜单/主菜单的 action 在菜单跟踪循环中触发，
        // 延后到菜单关闭后再切换激活策略并显示窗口，避免首次点击无反应。
        DispatchQueue.main.async { [weak self] in
            self?.settingsController.show()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return true
    }
}
