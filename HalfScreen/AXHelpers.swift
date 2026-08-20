import ApplicationServices
import AppKit

enum AXHelpers {
    static let fullScreenAttribute = "AXFullScreen" as CFString

    static func copyAttribute(_ element: AXUIElement, _ name: CFString) -> AnyObject? {
        var value: AnyObject?
        let status = AXUIElementCopyAttributeValue(element, name, &value)
        guard status == .success else { return nil }
        return value
    }

    static func windows(of app: AXUIElement) -> [AXUIElement] {
        (copyAttribute(app, kAXWindowsAttribute as CFString) as? [AXUIElement]) ?? []
    }

    static func focusedWindow(of app: AXUIElement) -> AXUIElement? {
        guard let value = copyAttribute(app, kAXFocusedWindowAttribute as CFString) else { return nil }
        return (value as! AXUIElement)
    }

    static func isMinimized(_ window: AXUIElement) -> Bool {
        (copyAttribute(window, kAXMinimizedAttribute as CFString) as? Bool) ?? false
    }

    static func isFullScreen(_ window: AXUIElement) -> Bool {
        (copyAttribute(window, fullScreenAttribute) as? Bool) ?? false
    }

    static func setFullScreen(_ window: AXUIElement, _ flag: Bool) {
        AXUIElementSetAttributeValue(window, fullScreenAttribute, flag as CFBoolean)
    }

    static func cocoaFrame(of window: AXUIElement) -> CGRect? {
        guard
            let posValue = copyAttribute(window, kAXPositionAttribute as CFString),
            let sizeValue = copyAttribute(window, kAXSizeAttribute as CFString)
        else { return nil }

        var origin = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(posValue as! AXValue, .cgPoint, &origin),
              AXValueGetValue(sizeValue as! AXValue, .cgSize, &size)
        else { return nil }

        return Geometry.cocoaRect(fromAX: CGRect(origin: origin, size: size))
    }

    static func setCocoaFrame(_ rect: CGRect, on window: AXUIElement) {
        let ax = Geometry.axRect(fromCocoa: rect)
        var origin = ax.origin
        var size = ax.size
        guard
            let pos = AXValueCreate(.cgPoint, &origin),
            let axSize = AXValueCreate(.cgSize, &size)
        else { return }

        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, pos)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, axSize)
    }

    static func role(_ window: AXUIElement) -> String {
        (copyAttribute(window, kAXRoleAttribute as CFString) as? String) ?? ""
    }

    static func identity(pid: pid_t, window: AXUIElement) -> String {
        let title = (copyAttribute(window, kAXTitleAttribute as CFString) as? String) ?? ""
        let subrole = (copyAttribute(window, kAXSubroleAttribute as CFString) as? String) ?? ""
        return "\(pid)|\(title)|\(subrole)|\(role(window))"
    }
}
