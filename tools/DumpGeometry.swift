import AppKit

@main
enum DumpGeometry {
    static func main() {
        let size = CGSize(width: 2398, height: 1800)
        for screen in NSScreen.screens {
            let full = screen.frame
            let visible = screen.visibleFrame
            let scale = screen.backingScaleFactor
            var resolved = size
            if size.width > full.width + 1 || size.height > full.height + 1 {
                resolved = CGSize(width: size.width / scale, height: size.height / scale)
            }
            let width = min(max(200, resolved.width), visible.width)
            let height = min(max(200, resolved.height), visible.height)
            let rightEdge = min(visible.maxX, full.maxX)
            let x = rightEdge - width
            let y = min(max(visible.midY - height / 2, visible.minY), visible.maxY - height)
            print("frame=\(full) visible=\(visible) scale=\(scale)")
            print("resolved=\(resolved) healthy=(\(x), \(y), \(width), \(height))")
        }
    }
}
