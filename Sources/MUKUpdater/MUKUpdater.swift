import AppKit
import Combine
import MacUtilityKit
import Sparkle
import SwiftUI

/// Self-updating for the menu bar apps, built on Sparkle 2.
///
/// The app's Info.plist provides `SUFeedURL`, `SUPublicEDKey`, `SUEnableAutomaticChecks` and
/// `SUAutomaticallyUpdate`. Updates are checked and downloaded in the background. Sparkle on its own
/// installs a downloaded update only when the app quits, which a menu bar app rarely does, so this
/// class takes over installation: it installs and relaunches as soon as `isIdle` says the app isn't
/// in the middle of something (for example a dictation).
///
/// Testing: `defaults write <bundle id> MUKUpdaterFeedURL <url>` points the app at another feed, and
/// `defaults write <bundle id> MUKUpdaterCheckOnLaunch -bool YES` checks right after launch.
@MainActor
public final class MUKUpdater: NSObject, ObservableObject {
    @Published public private(set) var canCheckForUpdates = false
    @Published public private(set) var automaticallyUpdates = true
    /// True while a downloaded update waits for the app to become idle.
    @Published public private(set) var isUpdatePending = false

    private let isIdle: () -> Bool
    private var controller: SPUStandardUpdaterController!
    private var pendingInstall: (() -> Void)?
    private var idleTimer: Timer?
    private var idleChecksPassed = 0

    /// - Parameter isIdle: whether the app may restart right now. Asked every few seconds while an
    ///   update is waiting; it must be true twice in a row, so a short pause doesn't count.
    public init(isIdle: @escaping () -> Bool = { true }) {
        self.isIdle = isIdle
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: nil)
        updater.publisher(for: \.canCheckForUpdates).assign(to: &$canCheckForUpdates)
        automaticallyUpdates = updater.automaticallyDownloadsUpdates
        if UserDefaults.standard.bool(forKey: "MUKUpdaterCheckOnLaunch") {
            updater.checkForUpdatesInBackground()
        }
    }

    public var updater: SPUUpdater { controller.updater }

    public var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    /// Shows Sparkle's standard window: up to date, or the update with its notes.
    public func checkForUpdates() {
        controller.checkForUpdates(nil)
    }

    public func setAutomaticallyUpdates(_ enabled: Bool) {
        if enabled { updater.automaticallyChecksForUpdates = true }
        updater.automaticallyDownloadsUpdates = enabled
        automaticallyUpdates = updater.automaticallyDownloadsUpdates
    }

    fileprivate func installWhenIdle(_ install: @escaping () -> Void) {
        pendingInstall = install
        isUpdatePending = true
        idleChecksPassed = 0
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tryInstall() }
        }
    }

    private func tryInstall() {
        guard let install = pendingInstall else { return }
        idleChecksPassed = isIdle() ? idleChecksPassed + 1 : 0
        guard idleChecksPassed >= 2 else { return }
        idleTimer?.invalidate()
        idleTimer = nil
        install()  // installs and relaunches; may be called again if termination is cancelled
    }
}

extension MUKUpdater: SPUUpdaterDelegate {
    nonisolated public func feedURLString(for updater: SPUUpdater) -> String? {
        UserDefaults.standard.string(forKey: "MUKUpdaterFeedURL")
    }

    nonisolated public func updater(
        _ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
        immediateInstallationBlock immediateInstallHandler: @escaping () -> Void
    ) -> Bool {
        MainActor.assumeIsolated { installWhenIdle(immediateInstallHandler) }
        return true
    }
}

/// Settings rows: install updates automatically, and check now.
public struct MUKUpdateSettings: View {
    @ObservedObject private var updater: MUKUpdater

    public init(updater: MUKUpdater) {
        self.updater = updater
    }

    public var body: some View {
        MUKSettingsRow(
            title: "Install updates automatically",
            detail: updater.isUpdatePending
                ? "An update is ready and installs when the app is idle."
                : "Checks daily and installs in the background. Version \(updater.currentVersion).",
            systemImage: "arrow.down.circle")
        {
            Toggle("", isOn: Binding(get: { updater.automaticallyUpdates }, set: { updater.setAutomaticallyUpdates($0) }))
                .labelsHidden()
                .toggleStyle(.switch)
        }
        MUKSettingsRow(title: "Check for updates", detail: nil, systemImage: "arrow.triangle.2.circlepath") {
            Button("Check Now") { updater.checkForUpdates() }
                .disabled(!updater.canCheckForUpdates)
        }
    }
}
