import AppKit
import CoreGraphics
import DisplayCore
import DisplayHardwareCG

/// Wires the controller to the OS: launch, quit, signals, plug/unplug events.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static var controller: DisplayController!
    private var signalSources: [DispatchSourceSignal] = []
    private var pendingReconfiguration: DispatchWorkItem?
    private let spotlightRefresher = SpotlightRefresher()
    private static weak var shared: AppDelegate?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // no Dock icon, also under `swift run`
        Self.shared = self
        let refresher = spotlightRefresher
        Self.controller.onLayoutChange = { refresher.scheduleRestart() }
        Self.controller.launch()
        FileHandle.standardError.write(Data("DisplayToggle: launched, re-enabled all displays\n".utf8))
        installSignalHandlers()
        CGDisplayRegisterReconfigurationCallback(Self.reconfigurationCallback, nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        Self.controller.shutdown()
    }

    private func installSignalHandlers() {
        for sig in [SIGINT, SIGTERM] {
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler {
                MainActor.assumeIsolated {
                    Self.controller.shutdown()
                    FileHandle.standardError.write(Data("DisplayToggle: signal \(sig), re-enabled all displays\n".utf8))
                    exit(0)
                }
            }
            source.resume()
            signalSources.append(source)
        }
    }

    private static let reconfigurationCallback: CGDisplayReconfigurationCallBack = { _, flags, _ in
        guard !flags.contains(.beginConfigurationFlag) else { return }
        DispatchQueue.main.async {
            MainActor.assumeIsolated { AppDelegate.shared?.scheduleReconfiguration() }
        }
    }

    /// Coalesces the burst of callbacks macOS sends for one change.
    private func scheduleReconfiguration() {
        pendingReconfiguration?.cancel()
        let work = DispatchWorkItem { Self.controller.handleReconfiguration() }
        pendingReconfiguration = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }
}
