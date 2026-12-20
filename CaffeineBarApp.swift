import AppKit
import SwiftUI

@main
struct CaffeineBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var manager: CaffeinateManager
    @StateObject private var loginItemManager: LoginItemManager

    init() {
        let manager = CaffeinateManager()
        let loginItemManager = LoginItemManager()
        _manager = StateObject(wrappedValue: manager)
        _loginItemManager = StateObject(wrappedValue: loginItemManager)
        AppDelegate.manager = manager
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(manager: manager, loginItemManager: loginItemManager)
        } label: {
            Image(systemName: manager.isActive ? "cup.and.saucer.fill" : "cup.and.saucer")
                .accessibilityLabel("CaffeineBar")
        }
        .menuBarExtraStyle(.menu)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    static var manager: CaffeinateManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        terminateIfAlreadyRunning()
    }

    func applicationWillTerminate(_ notification: Notification) {
        Self.manager?.shutdown()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func terminateIfAlreadyRunning() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != currentPID }
        if !others.isEmpty {
            NSApp.terminate(nil)
        }
    }
}
