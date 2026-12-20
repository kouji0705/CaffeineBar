import AppKit
import SwiftUI

struct MenuBarView: View {
    @ObservedObject var manager: CaffeinateManager
    @ObservedObject var loginItemManager: LoginItemManager

    var body: some View {
        Label {
            Text("CaffeineBar")
        } icon: {
            Image(nsImage: MenuBarIcon.image(isActive: manager.isActive))
        }
            .onAppear {
                loginItemManager.refresh()
                manager.menuDidAppear()
            }
            .onDisappear {
                manager.menuDidDisappear()
            }

        Text("状態：\(manager.state.statusText)")

        if let timeText = manager.state.timeText(at: manager.now) {
            Text(timeText)
        }

        if let error = manager.lastErrorMessage {
            Text(error)
        }

        Button(manager.isActive ? "スリープ防止を解除" : "スリープ防止を開始") {
            manager.toggle()
        }

        Divider()

        Text("実行時間")

        ForEach(CaffeinateDuration.allCases) { duration in
            Button {
                manager.selectDuration(duration)
            } label: {
                if manager.selectedDuration == duration {
                    Text("✓ \(duration.title)")
                } else {
                    Text(duration.title)
                }
            }
        }

        Divider()

        Toggle("ディスプレイのスリープも防止", isOn: displaySleepBinding)
        Toggle("ログイン時に起動", isOn: loginItemBinding)

        if let loginError = loginItemManager.lastErrorMessage {
            Text(loginError)
        }

        Divider()

        Button("終了") {
            manager.shutdown()
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private var displaySleepBinding: Binding<Bool> {
        Binding(
            get: { manager.preventDisplaySleep },
            set: { manager.setPreventDisplaySleep($0) }
        )
    }

    private var loginItemBinding: Binding<Bool> {
        Binding(
            get: { loginItemManager.isEnabled },
            set: { loginItemManager.setEnabled($0) }
        )
    }
}
