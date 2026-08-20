import AppKit
import ApplicationServices
import os

@MainActor
final class FullscreenClamper {
    private let logger = Logger(subsystem: "com.halfscreen.HalfScreen", category: "clamp")
    private let ownBundleID = Bundle.main.bundleIdentifier
    private var timer: Timer?
    private var pendingUnfullscreen: Set<String> = []
    private var lastApplied: [String: CGRect] = [:]

    var isEnabled = true
    var healthySize = CGSize(width: 2398, height: 1800)

    func start() {
        stop()
        let timer = Timer(timeInterval: 0.28, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        timer.tolerance = 0.08
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        logger.notice("Clamper started, healthySize=\(String(describing: self.healthySize), privacy: .public) trusted=\(AXIsProcessTrusted())")
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func clampFocusedWindow() {
        guard AXIsProcessTrusted() else { return }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != ownBundleID
        else { return }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        if let window = AXHelpers.focusedWindow(of: axApp) {
            applyHealthyFrame(to: window, pid: app.processIdentifier, force: true)
        }
    }

    private func tick() {
        guard isEnabled, AXIsProcessTrusted() else { return }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier != ownBundleID,
              !app.isTerminated
        else { return }

        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        for window in AXHelpers.windows(of: axApp) {
            evaluate(window, pid: app.processIdentifier)
        }
    }

    private func evaluate(_ window: AXUIElement, pid: pid_t) {
        guard AXHelpers.role(window) == kAXWindowRole as String else { return }
        guard !AXHelpers.isMinimized(window) else { return }

        let id = AXHelpers.identity(pid: pid, window: window)
        if pendingUnfullscreen.contains(id) { return }

        if AXHelpers.isFullScreen(window) {
            pendingUnfullscreen.insert(id)
            AXHelpers.setFullScreen(window, false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
                guard let self else { return }
                self.applyHealthyFrame(to: window, pid: pid, force: true)
                self.pendingUnfullscreen.remove(id)
            }
            return
        }

        guard let frame = AXHelpers.cocoaFrame(of: window),
              let screen = Geometry.screenContaining(cocoaRect: frame)
        else { return }

        guard Geometry.shouldApply(healthySize, on: screen) else { return }
        guard Geometry.fillsDisplay(frame, on: screen) else { return }
        applyHealthyFrame(to: window, pid: pid, force: false)
    }

    private func applyHealthyFrame(to window: AXUIElement, pid: pid_t, force: Bool) {
        guard let frame = AXHelpers.cocoaFrame(of: window),
              let screen = Geometry.screenContaining(cocoaRect: frame),
              Geometry.shouldApply(healthySize, on: screen)
        else { return }

        let target = Geometry.healthyFrame(on: screen, size: healthySize)
        let id = AXHelpers.identity(pid: pid, window: window)

        if !force, Geometry.isNearlyEqual(frame, target) { return }
        if let previous = lastApplied[id], Geometry.isNearlyEqual(previous, target), Geometry.isNearlyEqual(frame, target) {
            return
        }

        AXHelpers.setCocoaFrame(target, on: window)
        lastApplied[id] = target
        logger.notice("Clamped \(id, privacy: .public) to \(String(describing: target), privacy: .public)")
        if lastApplied.count > 80 {
            lastApplied.removeAll()
        }
    }
}
