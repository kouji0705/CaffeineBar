import XCTest
@testable import CaffeineBar

@MainActor
final class CaffeinateManagerTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "CaffeineBarTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testStartAndStop() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.start()

        XCTAssertTrue(manager.isActive)
        XCTAssertTrue(manager.isOwnedProcessRunning)
        XCTAssertEqual(launcher.launchedArguments.count, 1)
        XCTAssertTrue(launcher.launchedArguments[0].contains("-i"))
        XCTAssertTrue(launcher.launchedArguments[0].contains("-w"))
        XCTAssertFalse(launcher.launchedArguments[0].contains("-d"))

        manager.stop()

        XCTAssertFalse(manager.isActive)
        XCTAssertFalse(manager.isOwnedProcessRunning)
        XCTAssertEqual(launcher.processes[0].terminateCount, 1)
    }

    func testSelectingDurationStartsImmediately() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.selectDuration(.minutes15)

        XCTAssertTrue(manager.isActive)
        XCTAssertEqual(manager.selectedDuration, .minutes15)
        XCTAssertEqual(launcher.launchedArguments[0].prefix(3), ["-i", "-t", "900"])
    }

    func testAutoStopAfterDuration() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.startForTesting(seconds: 1)
        XCTAssertTrue(manager.isActive)

        let expectation = expectation(description: "duration elapsed")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            manager.refreshNow()
            XCTAssertFalse(manager.isActive)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 3)
    }

    func testChangingDurationWhileRunningRestartsTimer() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.selectDuration(.minutes15)
        let firstPID = manager.ownedProcessIdentifier
        let firstEnd = manager.state.endsAt

        manager.selectDuration(.minutes30)

        XCTAssertTrue(manager.isActive)
        XCTAssertEqual(manager.selectedDuration, .minutes30)
        XCTAssertNotEqual(manager.ownedProcessIdentifier, firstPID)
        XCTAssertEqual(launcher.processes[0].terminateCount, 1)
        XCTAssertEqual(launcher.launchedArguments.count, 2)
        XCTAssertEqual(launcher.launchedArguments[1].prefix(3), ["-i", "-t", "1800"])
        XCTAssertNotEqual(manager.state.endsAt, firstEnd)
        XCTAssertEqual(launcher.runningProcessCount, 1)
    }

    func testDisplaySleepChangeDoesNotResetRemainingTime() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.selectDuration(.hour1)
        let originalEnd = manager.state.endsAt
        XCTAssertNotNil(originalEnd)

        manager.setPreventDisplaySleep(true)

        XCTAssertTrue(manager.isActive)
        XCTAssertTrue(manager.preventDisplaySleep)
        XCTAssertEqual(manager.state.endsAt, originalEnd)
        XCTAssertEqual(launcher.launchedArguments.count, 2)
        XCTAssertTrue(launcher.launchedArguments[1].contains("-d"))
        XCTAssertTrue(launcher.launchedArguments[1].contains("-i"))
        XCTAssertEqual(launcher.processes[0].terminateCount, 1)
        XCTAssertEqual(launcher.runningProcessCount, 1)

        let timeoutIndex = launcher.launchedArguments[1].firstIndex(of: "-t")
        XCTAssertNotNil(timeoutIndex)
        let timeout = Int(launcher.launchedArguments[1][timeoutIndex! + 1]) ?? 0
        XCTAssertGreaterThan(timeout, 3500)
        XCTAssertLessThanOrEqual(timeout, 3600)
    }

    func testDoubleStartDoesNotLeaveTwoProcesses() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.start()
        manager.start()

        XCTAssertEqual(launcher.runningProcessCount, 1)
        XCTAssertEqual(launcher.processes[0].terminateCount, 1)
        XCTAssertTrue(launcher.processes[1].isRunning)
    }

    func testProcessExitSynchronizesState() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.start()
        XCTAssertTrue(manager.isActive)

        let expectation = expectation(description: "process exit")
        launcher.processes[0].simulateUnexpectedExit()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertFalse(manager.isActive)
            XCTAssertFalse(manager.isOwnedProcessRunning)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
    }

    func testShutdownReleasesOwnedProcess() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.start()
        manager.shutdown()

        XCTAssertFalse(manager.isActive)
        XCTAssertEqual(launcher.processes[0].terminateCount, 1)
        XCTAssertFalse(launcher.processes[0].isRunning)
    }

    func testDoesNotUseDisplaySleepFlagByDefault() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        XCTAssertFalse(manager.preventDisplaySleep)
        manager.start()
        XCTAssertFalse(launcher.launchedArguments[0].contains("-d"))
    }

    func testPersistsDurationAndDisplaySetting() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.selectDuration(.hours4)
        manager.setPreventDisplaySleep(true)
        manager.stop()

        let restored = makeManager(launcher: MockCaffeinateLauncher())
        XCTAssertEqual(restored.selectedDuration, .hours4)
        XCTAssertTrue(restored.preventDisplaySleep)
        XCTAssertFalse(restored.isActive)
    }

    func testUnlimitedUsesElapsedTimeAndWatchFlag() {
        let launcher = MockCaffeinateLauncher()
        let manager = makeManager(launcher: launcher)

        manager.selectDuration(.unlimited)

        XCTAssertTrue(manager.isActive)
        XCTAssertNil(manager.state.endsAt)
        XCTAssertFalse(launcher.launchedArguments[0].contains("-t"))
        XCTAssertTrue(launcher.launchedArguments[0].contains("-w"))
        XCTAssertEqual(manager.state.timeText(at: manager.now)?.hasPrefix("経過時間："), true)
    }

    func testRealCaffeinateStartStopAndRelease() throws {
        let manager = CaffeinateManager(
            launcher: FoundationCaffeinateLauncher(),
            defaults: defaults,
            watchedPID: ProcessInfo.processInfo.processIdentifier
        )

        manager.startForTesting(seconds: 30)
        XCTAssertTrue(manager.isActive)
        let pid = try XCTUnwrap(manager.ownedProcessIdentifier)
        XCTAssertTrue(processExists(pid))

        manager.stop()
        XCTAssertFalse(manager.isActive)

        let expectation = expectation(description: "real caffeinate exits")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            XCTAssertFalse(self.processExists(pid))
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
    }

    func testRealCaffeinateShutdownReleasesProcess() throws {
        let manager = CaffeinateManager(
            launcher: FoundationCaffeinateLauncher(),
            defaults: defaults,
            watchedPID: ProcessInfo.processInfo.processIdentifier
        )

        manager.startForTesting(seconds: 30)
        let pid = try XCTUnwrap(manager.ownedProcessIdentifier)
        manager.shutdown()

        let expectation = expectation(description: "shutdown releases caffeinate")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            XCTAssertFalse(self.processExists(pid))
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
    }

    private func makeManager(launcher: MockCaffeinateLauncher) -> CaffeinateManager {
        CaffeinateManager(
            launcher: launcher,
            defaults: defaults,
            watchedPID: 4242
        )
    }

    private func processExists(_ pid: Int32) -> Bool {
        kill(pid, 0) == 0
    }
}

final class MockCaffeinateProcess: CaffeinateProcess {
    let processIdentifier: Int32
    private(set) var isRunning = true
    private(set) var terminateCount = 0
    private var handler: ((Int32) -> Void)?

    init(pid: Int32) {
        processIdentifier = pid
    }

    func terminate() {
        guard isRunning else { return }
        terminateCount += 1
        isRunning = false
        handler?(15)
    }

    func setTerminationHandler(_ handler: @escaping (Int32) -> Void) {
        self.handler = handler
    }

    func simulateUnexpectedExit() {
        guard isRunning else { return }
        isRunning = false
        handler?(1)
    }
}

final class MockCaffeinateLauncher: CaffeinateProcessLaunching {
    private(set) var launchedArguments: [[String]] = []
    private(set) var processes: [MockCaffeinateProcess] = []
    private var nextPID: Int32 = 1000

    var runningProcessCount: Int {
        processes.filter(\.isRunning).count
    }

    func launch(arguments: [String]) throws -> CaffeinateProcess {
        launchedArguments.append(arguments)
        let process = MockCaffeinateProcess(pid: nextPID)
        nextPID += 1
        processes.append(process)
        return process
    }
}

final class CaffeinateStateTests: XCTestCase {
    func testFormatHMS() {
        XCTAssertEqual(CaffeinateState.formatHMS(0), "00:00:00")
        XCTAssertEqual(CaffeinateState.formatHMS(3661), "01:01:01")
    }

    func testRemainingAndElapsedText() {
        let start = Date(timeIntervalSince1970: 1_000)
        var state = CaffeinateState(
            isActive: true,
            duration: .hour1,
            preventDisplaySleep: false,
            startedAt: start,
            endsAt: start.addingTimeInterval(3600)
        )
        XCTAssertEqual(state.timeText(at: start.addingTimeInterval(38)), "残り時間：00:59:22")

        state.duration = .unlimited
        state.endsAt = nil
        XCTAssertEqual(state.timeText(at: start.addingTimeInterval(38)), "経過時間：00:00:38")
    }
}
