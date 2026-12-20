import Foundation

protocol CaffeinateProcess: AnyObject {
    var processIdentifier: Int32 { get }
    var isRunning: Bool { get }
    func terminate()
    func setTerminationHandler(_ handler: @escaping (Int32) -> Void)
}

protocol CaffeinateProcessLaunching {
    func launch(arguments: [String]) throws -> CaffeinateProcess
}

final class FoundationCaffeinateProcess: CaffeinateProcess {
    private let process: Process

    init(process: Process) {
        self.process = process
    }

    var processIdentifier: Int32 { process.processIdentifier }
    var isRunning: Bool { process.isRunning }

    func terminate() {
        guard process.isRunning else { return }
        process.terminate()
    }

    func setTerminationHandler(_ handler: @escaping (Int32) -> Void) {
        process.terminationHandler = { process in
            handler(process.terminationStatus)
        }
    }
}

struct FoundationCaffeinateLauncher: CaffeinateProcessLaunching {
    var executablePath: String = "/usr/bin/caffeinate"

    func launch(arguments: [String]) throws -> CaffeinateProcess {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        return FoundationCaffeinateProcess(process: process)
    }
}

enum CaffeinatePreferences {
    static let durationKey = "selectedDuration"
    static let preventDisplaySleepKey = "preventDisplaySleep"
}

@MainActor
final class CaffeinateManager: ObservableObject {
    @Published private(set) var state: CaffeinateState
    @Published private(set) var now: Date
    @Published private(set) var lastErrorMessage: String?

    var selectedDuration: CaffeinateDuration { state.duration }
    var preventDisplaySleep: Bool { state.preventDisplaySleep }
    var isActive: Bool { state.isActive }
    var ownedProcessIdentifier: Int32? { process?.processIdentifier }
    var isOwnedProcessRunning: Bool { process?.isRunning == true }

    private let launcher: CaffeinateProcessLaunching
    private let defaults: UserDefaults
    private let watchedPID: Int32
    private let clock: () -> Date

    private var process: CaffeinateProcess?
    private var launchGeneration = 0
    private var expirationTimer: Timer?
    private var displayTimer: Timer?

    init(
        launcher: CaffeinateProcessLaunching = FoundationCaffeinateLauncher(),
        defaults: UserDefaults = .standard,
        watchedPID: Int32 = ProcessInfo.processInfo.processIdentifier,
        clock: @escaping () -> Date = Date.init
    ) {
        self.launcher = launcher
        self.defaults = defaults
        self.watchedPID = watchedPID
        self.clock = clock
        self.now = clock()

        let storedDuration = defaults.string(forKey: CaffeinatePreferences.durationKey)
            .flatMap(CaffeinateDuration.init(rawValue:)) ?? .default
        let storedDisplay = defaults.object(forKey: CaffeinatePreferences.preventDisplaySleepKey) as? Bool ?? false

        self.state = CaffeinateState(
            isActive: false,
            duration: storedDuration,
            preventDisplaySleep: storedDisplay,
            startedAt: nil,
            endsAt: nil
        )
    }

    func start() {
        start(duration: state.duration)
    }

    func stop() {
        stopInternal(clearError: true)
    }

    func toggle() {
        if state.isActive {
            stop()
        } else {
            start()
        }
    }

    /// Selecting a duration starts (or restarts) sleep prevention immediately.
    func selectDuration(_ duration: CaffeinateDuration) {
        persistDuration(duration)
        start(duration: duration)
    }

    /// Changing display-sleep policy must not reset the remaining duration.
    func setPreventDisplaySleep(_ enabled: Bool) {
        guard state.preventDisplaySleep != enabled else { return }
        state.preventDisplaySleep = enabled
        defaults.set(enabled, forKey: CaffeinatePreferences.preventDisplaySleepKey)

        guard state.isActive else { return }
        relaunchKeepingSchedule()
    }

    func menuDidAppear() {
        refreshNow()
        startDisplayTimerIfNeeded()
    }

    func menuDidDisappear() {
        stopDisplayTimer()
    }

    /// Called when the app is quitting so only our caffeinate process is released.
    func shutdown() {
        stopDisplayTimer()
        stopInternal(clearError: false)
    }

    func refreshNow() {
        now = clock()
        if state.isActive, let endsAt = state.endsAt, now >= endsAt {
            stopInternal(clearError: false)
        } else if state.isActive, process?.isRunning != true {
            handleOwnedProcessExit()
        }
    }

    /// Test helper: start with an explicit timeout in seconds. `nil` is unlimited.
    func startForTesting(seconds: TimeInterval?) {
        start(duration: state.duration, timeoutSeconds: seconds)
    }

    private func start(duration: CaffeinateDuration) {
        start(duration: duration, timeoutSeconds: duration.seconds)
    }

    private func start(duration: CaffeinateDuration, timeoutSeconds: TimeInterval?) {
        lastErrorMessage = nil
        persistDuration(duration)

        if state.isActive {
            stopOwnedProcess()
        }

        let startedAt = clock()
        let endsAt = timeoutSeconds.map { startedAt.addingTimeInterval($0) }

        state.duration = duration
        state.startedAt = startedAt
        state.endsAt = endsAt
        now = startedAt

        do {
            try launchOwnedProcess(remainingSeconds: timeoutSeconds)
            state.isActive = true
            scheduleExpirationTimer()
            startDisplayTimerIfNeeded()
        } catch {
            state.isActive = false
            state.startedAt = nil
            state.endsAt = nil
            lastErrorMessage = "caffeinate を起動できませんでした。"
        }
    }

    private func relaunchKeepingSchedule() {
        lastErrorMessage = nil
        let remaining = remainingSecondsForRelaunch()
        if let remaining, remaining <= 0 {
            stopInternal(clearError: false)
            return
        }

        stopOwnedProcess()
        do {
            try launchOwnedProcess(remainingSeconds: remaining)
            state.isActive = true
            scheduleExpirationTimer()
            startDisplayTimerIfNeeded()
        } catch {
            state.isActive = false
            state.startedAt = nil
            state.endsAt = nil
            lastErrorMessage = "caffeinate を再起動できませんでした。"
        }
    }

    private func remainingSecondsForRelaunch() -> TimeInterval? {
        guard let endsAt = state.endsAt else { return nil }
        return max(0, endsAt.timeIntervalSince(clock()))
    }

    private func launchOwnedProcess(remainingSeconds: TimeInterval?) throws {
        if process?.isRunning == true {
            stopOwnedProcess()
        }

        var arguments: [String] = ["-i"]
        if state.preventDisplaySleep {
            arguments.append("-d")
        }
        if let remainingSeconds {
            let timeout = max(1, Int(ceil(remainingSeconds)))
            arguments.append(contentsOf: ["-t", String(timeout)])
        }
        arguments.append(contentsOf: ["-w", String(watchedPID)])

        launchGeneration += 1
        let generation = launchGeneration
        let launched = try launcher.launch(arguments: arguments)
        launched.setTerminationHandler { [weak self] _ in
            Task { @MainActor in
                guard let self, self.launchGeneration == generation else { return }
                self.handleOwnedProcessExit()
            }
        }
        process = launched
    }

    private func handleOwnedProcessExit() {
        process = nil
        cancelExpirationTimer()
        stopDisplayTimer()
        state.isActive = false
        state.startedAt = nil
        state.endsAt = nil
        now = clock()
    }

    private func stopInternal(clearError: Bool) {
        if clearError {
            lastErrorMessage = nil
        }
        stopOwnedProcess()
        cancelExpirationTimer()
        stopDisplayTimer()
        state.isActive = false
        state.startedAt = nil
        state.endsAt = nil
        now = clock()
    }

    private func stopOwnedProcess() {
        launchGeneration += 1
        guard let process else { return }
        self.process = nil
        if process.isRunning {
            process.terminate()
        }
    }

    private func persistDuration(_ duration: CaffeinateDuration) {
        state.duration = duration
        defaults.set(duration.rawValue, forKey: CaffeinatePreferences.durationKey)
    }

    private func scheduleExpirationTimer() {
        cancelExpirationTimer()
        guard let endsAt = state.endsAt else { return }
        let interval = max(0.05, endsAt.timeIntervalSince(clock()))
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.refreshNow()
            }
        }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        expirationTimer = timer
    }

    private func cancelExpirationTimer() {
        expirationTimer?.invalidate()
        expirationTimer = nil
    }

    private func startDisplayTimerIfNeeded() {
        guard state.isActive else {
            stopDisplayTimer()
            return
        }
        guard displayTimer == nil else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshNow()
            }
        }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        displayTimer = timer
    }

    private func stopDisplayTimer() {
        displayTimer?.invalidate()
        displayTimer = nil
    }
}
