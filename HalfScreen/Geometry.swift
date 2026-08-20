import AppKit

enum Geometry {
    /// Convert an Accessibility top-left rect into Cocoa bottom-left coordinates.
    static func cocoaRect(fromAX rect: CGRect) -> CGRect {
        let primaryMaxY = NSScreen.screens.map(\.frame.maxY).max() ?? 0
        return CGRect(
            x: rect.origin.x,
            y: primaryMaxY - rect.origin.y - rect.height,
            width: rect.width,
            height: rect.height
        )
    }

    /// Convert a Cocoa rect into Accessibility top-left coordinates.
    static func axRect(fromCocoa rect: CGRect) -> CGRect {
        let primaryMaxY = NSScreen.screens.map(\.frame.maxY).max() ?? 0
        return CGRect(
            x: rect.origin.x,
            y: primaryMaxY - rect.origin.y - rect.height,
            width: rect.width,
            height: rect.height
        )
    }

    static func screenContaining(cocoaRect: CGRect) -> NSScreen? {
        let screens = NSScreen.screens
        return screens.max { a, b in
            a.frame.intersection(cocoaRect).area < b.frame.intersection(cocoaRect).area
        }
    }

    /// Healthy rectangle anchored to the right edge.
    /// Values larger than the current point-size desktop are treated as backing pixels.
    static func healthyFrame(on screen: NSScreen, size: CGSize) -> CGRect {
        let resolved = resolvedPointSize(size, on: screen)
        let full = screen.frame
        let visible = screen.visibleFrame
        let width = min(max(200, resolved.width), visible.width)
        let height = min(max(200, resolved.height), visible.height)
        let rightEdge = min(visible.maxX, full.maxX)
        let x = rightEdge - width
        let y = min(max(visible.midY - height / 2, visible.minY), visible.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    static func shouldApply(_ size: CGSize, on screen: NSScreen) -> Bool {
        let backing = CGSize(
            width: screen.frame.width * screen.backingScaleFactor,
            height: screen.frame.height * screen.backingScaleFactor
        )
        let fitsPoints = size.width <= screen.frame.width + 2 && size.height <= screen.frame.height + 2
        let fitsPixels = size.width <= backing.width + 2 && size.height <= backing.height + 2
        return fitsPoints || fitsPixels
    }

    static func resolvedPointSize(_ size: CGSize, on screen: NSScreen) -> CGSize {
        let full = screen.frame
        let scale = max(screen.backingScaleFactor, 1)
        if size.width > full.width + 1 || size.height > full.height + 1 {
            return CGSize(width: size.width / scale, height: size.height / scale)
        }
        return size
    }

    static func isNearlyEqual(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 16) -> Bool {
        abs(a.minX - b.minX) <= tolerance
            && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance
            && abs(a.height - b.height) <= tolerance
    }

    /// Native fullscreen fills `screen.frame`; the green-button zoom fills `visibleFrame`.
    static func fillsDisplay(_ cocoaRect: CGRect, on screen: NSScreen) -> Bool {
        isNearlyEqual(cocoaRect, screen.frame, tolerance: 8)
            || isNearlyEqual(cocoaRect, screen.visibleFrame, tolerance: 8)
    }
}

private extension CGRect {
    var area: CGFloat { max(0, width) * max(0, height) }
}
