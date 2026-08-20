import AppKit
import ApplicationServices
import ServiceManagement
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Keys.enabled)
            clamper.isEnabled = isEnabled
        }
    }

    @Published var healthyWidth: Double {
        didSet {
            UserDefaults.standard.set(healthyWidth, forKey: Keys.healthyWidth)
            syncClamperSize()
        }
    }

    @Published var healthyHeight: Double {
        didSet {
            UserDefaults.standard.set(healthyHeight, forKey: Keys.healthyHeight)
            syncClamperSize()
        }
    }

    @Published var isTrusted = AXIsProcessTrusted()
    @Published var launchAtLogin: Bool

    private let clamper = FullscreenClamper()
    private var trustTimer: Timer?

    private enum Keys {
        static let enabled = "enabled"
        static let healthyWidth = "healthyWidth"
        static let healthyHeight = "healthyHeight"
    }

    init() {
        let enabled = UserDefaults.standard.object(forKey: Keys.enabled) as? Bool ?? true
        let width = UserDefaults.standard.object(forKey: Keys.healthyWidth) as? Double ?? 2398
        let height = UserDefaults.standard.object(forKey: Keys.healthyHeight) as? Double ?? 1800
        isEnabled = enabled
        healthyWidth = width
        healthyHeight = height
        launchAtLogin = SMAppService.mainApp.status == .enabled
        clamper.isEnabled = enabled
        syncClamperSize()
        clamper.start()
        promptForTrustIfNeeded()
        trustTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.isTrusted = AXIsProcessTrusted()
            }
        }
    }

    func promptForTrustIfNeeded() {
        if !AXIsProcessTrusted() {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
        }
        isTrusted = AXIsProcessTrusted()
    }

    func openAccessibilitySettings() {
        let urls = [
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ]
        for string in urls {
            if let url = URL(string: string) {
                NSWorkspace.shared.open(url)
                return
            }
        }
    }

    var diagnosticsText: String {
        guard let screen = NSScreen.main else { return "未检测到屏幕" }
        let full = screen.frame
        let visible = screen.visibleFrame
        let backing = CGSize(
            width: full.width * screen.backingScaleFactor,
            height: full.height * screen.backingScaleFactor
        )
        let healthy = Geometry.healthyFrame(
            on: screen,
            size: CGSize(width: healthyWidth, height: healthyHeight)
        )
        return """
        辅助功能：\(isTrusted ? "已授权" : "未授权")
        桌面：\(Int(full.width))×\(Int(full.height)) 点 @\(screen.backingScaleFactor)x
        可见区：\(Int(visible.width))×\(Int(visible.height))
        物理像素：\(Int(backing.width))×\(Int(backing.height))
        将把窗口放到：x=\(Int(healthy.minX)) y=\(Int(healthy.minY)) \(Int(healthy.width))×\(Int(healthy.height))
        """
    }

    var resolvedSizeDescription: String {
        guard let screen = NSScreen.main else {
            return "\(Int(healthyWidth))×\(Int(healthyHeight))"
        }
        let resolved = Geometry.resolvedPointSize(
            CGSize(width: healthyWidth, height: healthyHeight),
            on: screen
        )
        let usesPixels = resolved.width != CGFloat(healthyWidth) || resolved.height != CGFloat(healthyHeight)
        let unit = usesPixels ? "点（已从像素换算）" : "点"
        return "\(Int(resolved.width.rounded()))×\(Int(resolved.height.rounded())) \(unit)，贴右"
    }

    private func syncClamperSize() {
        clamper.healthySize = CGSize(width: max(200, healthyWidth), height: max(200, healthyHeight))
    }

    func clampFocusedWindow() {
        clamper.clampFocusedWindow()
    }

    func toggleLaunchAtLogin(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
