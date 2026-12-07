import AppKit
@preconcurrency import ApplicationServices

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
    private var settings = ScrollSettings()
    private var eventTap: CFMachPort?
    private var eventSource: CFRunLoopSource?
    private var permissionTimer: Timer?

    private lazy var statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let statusLabel = NSMenuItem()
    private let setupItem = NSMenuItem(
        title: "授予輔助使用權限…",
        action: #selector(setUp),
        keyEquivalent: ""
    )
    private let mouseItem = NSMenuItem(title: "反轉滑鼠滾輪", action: #selector(toggleMouse), keyEquivalent: "")
    private let trackpadItem = NSMenuItem(title: "反轉觸控板", action: #selector(toggleTrackpad), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: [
            "reverseMouse": settings.reverseMouse,
            "reverseTrackpad": settings.reverseTrackpad
        ])
        settings.reverseMouse = defaults.bool(forKey: "reverseMouse")
        settings.reverseTrackpad = defaults.bool(forKey: "reverseTrackpad")

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusLabel.isEnabled = false
        let quitItem = NSMenuItem(title: "結束 Wheel Direction", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.target = NSApp
        for item in [setupItem, mouseItem, trackpadItem] {
            item.target = self
        }
        for item in [statusLabel, setupItem, .separator(), mouseItem, trackpadItem, .separator(), quitItem] {
            menu.addItem(item)
        }

        statusItem.menu = menu
        statusItem.button?.image = NSImage(systemSymbolName: "arrow.up.arrow.down", accessibilityDescription: "Wheel Direction")
        statusItem.button?.toolTip = "Wheel Direction"
        updateCheckmarks()
        refreshTap()
    }

    func menuWillOpen(_ menu: NSMenu) {
        refreshTap()
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        stopTap()
    }

    @objc private func toggleMouse() {
        settings.reverseMouse.toggle()
        defaults.set(settings.reverseMouse, forKey: "reverseMouse")
        updateCheckmarks()
    }

    @objc private func toggleTrackpad() {
        settings.reverseTrackpad.toggle()
        defaults.set(settings.reverseTrackpad, forKey: "reverseTrackpad")
        updateCheckmarks()
    }

    private func updateCheckmarks() {
        mouseItem.state = settings.reverseMouse ? .on : .off
        trackpadItem.state = settings.reverseTrackpad ? .on : .off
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

        guard permissionTimer == nil else { return }
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshTap() }
        }
    }

    private func refreshTap() {
        let isTrusted = AXIsProcessTrusted()
        if isTrusted {
            permissionTimer?.invalidate()
            permissionTimer = nil
            startTap()
        } else {
            stopTap()
        }

        setupItem.isHidden = eventTap != nil
        setupItem.title = isTrusted ? "重試啟用" : "授予輔助使用權限…"
        if eventTap != nil {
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
            return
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
