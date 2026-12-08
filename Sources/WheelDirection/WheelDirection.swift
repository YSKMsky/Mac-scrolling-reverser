import AppKit
@preconcurrency import ApplicationServices
import OSLog
import ServiceManagement

@main
struct WheelDirection {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let defaults = UserDefaults.standard
    private let loginService = SMAppService.mainApp
    private let logger = Logger(subsystem: "local.wheeldirection.app", category: "lifecycle")
    private var settings = ScrollSettings()
    private var eventTap: CFMachPort?
    private var eventSource: CFRunLoopSource?
    private var tapRetryTimer: Timer?

    private lazy var statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let statusLabel = NSMenuItem()
    private let setupItem = NSMenuItem(
        title: "授予輔助使用權限…",
        action: #selector(setUp),
        keyEquivalent: ""
    )
    private let mouseItem = NSMenuItem(title: "反轉滑鼠滾輪", action: #selector(toggleMouse), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "登入時啟動", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["reverseMouse": settings.reverseMouse])
        settings.reverseMouse = defaults.bool(forKey: "reverseMouse")

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusLabel.isEnabled = false
        let quitItem = NSMenuItem(title: "結束 Wheel Direction", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.target = NSApp
        for item in [setupItem, mouseItem, loginItem] {
            item.target = self
        }
        for item in [statusLabel, setupItem, .separator(), mouseItem, loginItem, .separator(), quitItem] {
            menu.addItem(item)
        }

        statusItem.menu = menu
        statusItem.button?.image = NSImage(systemSymbolName: "arrow.up.arrow.down", accessibilityDescription: "Wheel Direction")
        statusItem.button?.toolTip = "Wheel Direction"
        mouseItem.state = settings.reverseMouse ? .on : .off
        refreshTap()
        configureLoginItem()
        updateLoginItem()
    }

    func menuWillOpen(_ menu: NSMenu) {
        refreshTap()
        updateLoginItem()
    }

    func applicationWillTerminate(_ notification: Notification) {
        tapRetryTimer?.invalidate()
        stopTap()
    }

    @objc private func toggleMouse() {
        settings.reverseMouse.toggle()
        defaults.set(settings.reverseMouse, forKey: "reverseMouse")
        mouseItem.state = settings.reverseMouse ? .on : .off
        refreshTap()
    }

    private func configureLoginItem() {
        guard !defaults.bool(forKey: "didConfigureLoginItem") else { return }
        do {
            switch loginService.status {
            case .enabled, .requiresApproval:
                break
            default:
                try loginService.register()
            }
            defaults.set(true, forKey: "didConfigureLoginItem")
        } catch {
            logger.error("Could not register login item: \(error.localizedDescription, privacy: .public)")
        }
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            switch loginService.status {
            case .enabled:
                try loginService.unregister()
            case .requiresApproval:
                SMAppService.openSystemSettingsLoginItems()
            default:
                try loginService.register()
                if loginService.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "無法變更登入時啟動"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
        updateLoginItem()
    }

    private func updateLoginItem() {
        let status = loginService.status
        loginItem.state = status == .enabled ? .on : .off
        loginItem.title = status == .requiresApproval ? "允許登入時啟動…" : "登入時啟動"
    }

    @objc private func setUp() {
        guard !AXIsProcessTrusted() else {
            refreshTap()
            return
        }

        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }

        refreshTap()
    }

    private func refreshTap() {
        let isTrusted = AXIsProcessTrusted()
        if settings.reverseMouse && isTrusted {
            startTap()
        } else {
            stopTap()
        }

        let needsRetry = settings.reverseMouse && eventTap == nil
        if needsRetry && tapRetryTimer == nil {
            let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshTap() }
            }
            RunLoop.main.add(timer, forMode: .common)
            tapRetryTimer = timer
        } else if !needsRetry {
            tapRetryTimer?.invalidate()
            tapRetryTimer = nil
        }

        setupItem.isHidden = !needsRetry
        setupItem.title = isTrusted ? "重試啟用" : "授予輔助使用權限…"
        if !settings.reverseMouse {
            statusLabel.title = "已暫停"
        } else if eventTap != nil {
            statusLabel.title = "已啟用"
        } else {
            statusLabel.title = isTrusted ? "無法啟用滾動控制" : "需要輔助使用權限"
        }
    }

    private func startTap() {
        if let eventTap, CFMachPortIsValid(eventTap) {
            if !CGEvent.tapIsEnabled(tap: eventTap) {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            if CGEvent.tapIsEnabled(tap: eventTap) { return }
        }

        stopTap()
        let scrollMask = CGEventMask(1) << CGEventType.scrollWheel.rawValue
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: scrollMask,
            callback: { _, type, event, context in
                if let context {
                    // This tap is installed on the main run loop and its delegate outlives it.
                    MainActor.assumeIsolated {
                        let delegate = Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue()
                        if type == .scrollWheel {
                            delegate.settings.apply(to: event)
                        } else if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput,
                                  let tap = delegate.eventTap {
                            CGEvent.tapEnable(tap: tap, enable: true)
                        }
                    }
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ),
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else { return }

        eventTap = tap
        eventSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        guard CGEvent.tapIsEnabled(tap: tap) else {
            stopTap()
            return
        }
        logger.notice("Mouse scroll reversal is active")
    }

    private func stopTap() {
        if let eventSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), eventSource, .commonModes)
        }
        if let eventTap {
            CFMachPortInvalidate(eventTap)
        }
        eventSource = nil
        eventTap = nil
    }
}
