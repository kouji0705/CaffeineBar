import AppKit

enum MenuBarIcon {
    static func image(isActive: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            draw(isActive: isActive)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = isActive ? "スリープ防止中" : "スリープ防止オフ"
        return image
    }

    private static func draw(isActive: Bool) {
        NSColor.black.set()

        if isActive {
            drawSteam()
            drawFilledCup()
        } else {
            drawOutlineCup()
        }

        drawSaucer(filled: isActive)
    }

    private static func drawSteam() {
        let steam = NSBezierPath()
        steam.lineWidth = 1.15
        steam.lineCapStyle = .round

        steam.move(to: NSPoint(x: 5.4, y: 12.1))
        steam.curve(
            to: NSPoint(x: 5.6, y: 16.4),
            controlPoint1: NSPoint(x: 4.2, y: 13.4),
            controlPoint2: NSPoint(x: 6.8, y: 14.8)
        )

        steam.move(to: NSPoint(x: 8.3, y: 12.3))
        steam.curve(
            to: NSPoint(x: 8.5, y: 16.8),
            controlPoint1: NSPoint(x: 7.1, y: 13.7),
            controlPoint2: NSPoint(x: 9.7, y: 15.1)
        )

        steam.move(to: NSPoint(x: 11.1, y: 12.1))
        steam.curve(
            to: NSPoint(x: 11.3, y: 16.3),
            controlPoint1: NSPoint(x: 9.9, y: 13.4),
            controlPoint2: NSPoint(x: 12.5, y: 14.7)
        )

        steam.stroke()
    }

    private static func drawFilledCup() {
        let cup = NSBezierPath(roundedRect: NSRect(x: 3.3, y: 4.3, width: 9.2, height: 7.2), xRadius: 1.5, yRadius: 1.5)
        cup.fill()
        drawHandle(filled: true)
    }

    private static func drawOutlineCup() {
        let cup = NSBezierPath(roundedRect: NSRect(x: 3.5, y: 3.6, width: 9.0, height: 8.4), xRadius: 1.6, yRadius: 1.6)
        cup.lineWidth = 1.25
        cup.stroke()
        drawHandle(filled: false)
    }

    private static func drawHandle(filled: Bool) {
        let handle = NSBezierPath()
        handle.lineWidth = filled ? 1.35 : 1.2
        handle.lineCapStyle = .round
        let originY = filled ? 7.7 : 7.6
        handle.appendArc(
            withCenter: NSPoint(x: 13.15, y: originY),
            radius: 2.15,
            startAngle: -78,
            endAngle: 78
        )
        handle.stroke()
    }

    private static func drawSaucer(filled: Bool) {
        let saucer = NSBezierPath(roundedRect: NSRect(x: 2.4, y: filled ? 2.3 : 1.8, width: 11.0, height: 1.35), xRadius: 0.7, yRadius: 0.7)
        if filled {
            saucer.fill()
        } else {
            saucer.lineWidth = 1.15
            saucer.stroke()
        }
    }
}
