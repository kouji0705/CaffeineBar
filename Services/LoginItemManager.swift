import Foundation
import ServiceManagement

@MainActor
final class LoginItemManager: ObservableObject {
    @Published private(set) var isEnabled: Bool
    @Published private(set) var lastErrorMessage: String?

    init() {
        isEnabled = Self.currentStatusEnabled()
    }

    func refresh() {
        isEnabled = Self.currentStatusEnabled()
    }

    func setEnabled(_ enabled: Bool) {
        lastErrorMessage = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            lastErrorMessage = enabled
                ? "ログイン時の起動を有効にできませんでした。"
                : "ログイン時の起動を無効にできませんでした。"
        }
        refresh()
    }

    private static func currentStatusEnabled() -> Bool {
        SMAppService.mainApp.status == .enabled
    }
}
