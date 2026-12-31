import SwiftUI
import UIKit

/// The daily refresh is SideDock's own "Refresh SideDock Apps" action, run by a personal automation
/// in Apple's Shortcuts app. The local tunnel stays on in WireGuard, so no other steps are needed.
enum RefreshShortcut {
    static let shortcutsURL = URL(string: "shortcuts://")!
    /// Written by RefreshManagedAppsIntent when it starts, which also clears the outcome.
    static let lastAttemptKey = "sidedock.automation.last-attempt"
    /// Written by RefreshManagedAppsIntent when it finishes.
    static let lastOutcomeKey = "sidedock.automation.last-outcome"
}

/// Shows how the last automatic refresh went, whether it was run by hand or by the automation.
struct ShortcutTestPanel: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(RefreshShortcut.lastOutcomeKey) private var lastOutcome = ""
    @State private var lastAttempt: Date?

    var body: some View {
        Group {
            if let lastAttempt {
                let time = lastAttempt.formatted(date: .abbreviated, time: .shortened)
                switch RefreshShortcutOutcome(rawValue: lastOutcome) {
                case .success?:
                    Label("Refresh worked · \(time)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                case .alreadyRefreshed?:
                    Label("Already refreshed today · \(time)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                case .noEligibleApps?:
                    Label("It ran, but there are no apps to refresh yet · \(time)", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                case .connectionUnavailable?:
                    Label("It ran, but couldn’t reach this iPhone. Check Wi-Fi and the WireGuard tunnel · \(time)", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                case .partialFailure?, .operationUnavailable?, .appListUnavailable?:
                    Label("It ran, but the refresh didn’t finish · \(time)", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                case nil:
                    Label("Started \(time), with no result yet", systemImage: "hourglass")
                        .foregroundStyle(.secondary)
                }
            }
            Link(destination: RefreshShortcut.shortcutsURL) {
                Label("Test in Shortcuts", systemImage: "play.circle")
            }
        }
        .task { reload() }
        .onChange(of: lastOutcome) { reload() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { reload() }
        }
    }

    private func reload() {
        lastAttempt = UserDefaults.standard.object(forKey: RefreshShortcut.lastAttemptKey) as? Date
    }
}
