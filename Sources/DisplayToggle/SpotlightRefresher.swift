import AppKit

/// Works around a macOS 27 bug: after a display is switched on or off with
/// CGSConfigureDisplayEnabled, Spotlight's panel (hosted by the "Siri AI" process,
/// bundle id com.apple.campo) can keep the old screen layout and draw off-screen.
/// Re-scanning displays doesn't help; restarting the process does (it relaunches
/// on demand). Seen and verified on macOS 27.2.1.
@MainActor
final class SpotlightRefresher {
    private static let bundleID = "com.apple.campo"
    private var pending: DispatchWorkItem?

    /// Restarts the process shortly after the last change, once the layout settled.
    func scheduleRestart() {
        pending?.cancel()
        let work = DispatchWorkItem { Self.restart() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    private static func restart() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
            kill(app.processIdentifier, SIGTERM)
        }
    }
}
