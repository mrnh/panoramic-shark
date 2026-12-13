import AppKit

/// Menu bar icon: a shark fin over a wave, drawn as a template image so it
/// follows the menu bar's light/dark appearance.
enum SharkFinIcon {
    static let image: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setFill()
            NSColor.black.setStroke()

            let fin = NSBezierPath()
            fin.move(to: NSPoint(x: 3, y: 6))
            // Leading edge sweeps up and back to the tip.
            fin.curve(to: NSPoint(x: 12.5, y: 16.5),
                      controlPoint1: NSPoint(x: 6.5, y: 8.5),
                      controlPoint2: NSPoint(x: 9, y: 14.5))
            // Trailing edge: concave curve down to the water.
            fin.curve(to: NSPoint(x: 14, y: 6),
                      controlPoint1: NSPoint(x: 11.5, y: 12.5),
                      controlPoint2: NSPoint(x: 12, y: 8.5))
            fin.close()
            fin.fill()

            let wave = NSBezierPath()
            wave.lineWidth = 1.5
            wave.lineCapStyle = .round
            wave.move(to: NSPoint(x: 1, y: 4))
            wave.curve(to: NSPoint(x: 9, y: 4), controlPoint1: NSPoint(x: 3.5, y: 6), controlPoint2: NSPoint(x: 6.5, y: 2))
            wave.curve(to: NSPoint(x: 17, y: 4), controlPoint1: NSPoint(x: 11.5, y: 6), controlPoint2: NSPoint(x: 14.5, y: 2))
            wave.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Displays"
        return image
    }()
}
