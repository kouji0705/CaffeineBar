import AppKit
import Foundation

let outputDir = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : FileManager.default.currentDirectoryPath

let sizes: [(name: String, points: Int, scale: Int)] = [
    ("icon_16x16.png", 16, 1),
    ("icon_16x16@2x.png", 16, 2),
    ("icon_32x32.png", 32, 1),
    ("icon_32x32@2x.png", 32, 2),
    ("icon_128x128.png", 128, 1),
    ("icon_128x128@2x.png", 128, 2),
    ("icon_256x256.png", 256, 1),
    ("icon_256x256@2x.png", 256, 2),
    ("icon_512x512.png", 512, 1),
    ("icon_512x512@2x.png", 512, 2),
]

func drawIcon(pixelSize: Int) -> NSImage {
    let size = NSSize(width: pixelSize, height: pixelSize)
    let image = NSImage(size: size)
    image.lockFocus()

    let rect = NSRect(origin: .zero, size: size)
    let inset = CGFloat(pixelSize) * 0.08
    let rounded = NSBezierPath(roundedRect: rect.insetBy(dx: inset, dy: inset), xRadius: CGFloat(pixelSize) * 0.22, yRadius: CGFloat(pixelSize) * 0.22)
    NSColor(calibratedRed: 0.36, green: 0.22, blue: 0.14, alpha: 1).setFill()
    rounded.fill()

    let cupWidth = CGFloat(pixelSize) * 0.42
    let cupHeight = CGFloat(pixelSize) * 0.30
    let cupX = (CGFloat(pixelSize) - cupWidth) * 0.42
    let cupY = CGFloat(pixelSize) * 0.30
    let cupRect = NSRect(x: cupX, y: cupY, width: cupWidth, height: cupHeight)
    let cup = NSBezierPath(roundedRect: cupRect, xRadius: CGFloat(pixelSize) * 0.04, yRadius: CGFloat(pixelSize) * 0.04)
    NSColor(calibratedRed: 0.96, green: 0.93, blue: 0.88, alpha: 1).setFill()
    cup.fill()

    let handle = NSBezierPath()
    handle.lineWidth = max(1.5, CGFloat(pixelSize) * 0.045)
    let handleRect = NSRect(
        x: cupRect.maxX - CGFloat(pixelSize) * 0.02,
        y: cupRect.minY + cupHeight * 0.18,
        width: CGFloat(pixelSize) * 0.16,
        height: cupHeight * 0.62
    )
    handle.appendArc(
        withCenter: NSPoint(x: handleRect.midX, y: handleRect.midY),
        radius: handleRect.height * 0.48,
        startAngle: -70,
        endAngle: 70
    )
    NSColor(calibratedRed: 0.96, green: 0.93, blue: 0.88, alpha: 1).setStroke()
    handle.stroke()

    let saucer = NSBezierPath(roundedRect: NSRect(
        x: cupX - CGFloat(pixelSize) * 0.06,
        y: cupY - CGFloat(pixelSize) * 0.07,
        width: cupWidth + CGFloat(pixelSize) * 0.12,
        height: CGFloat(pixelSize) * 0.06
    ), xRadius: CGFloat(pixelSize) * 0.03, yRadius: CGFloat(pixelSize) * 0.03)
    NSColor(calibratedRed: 0.90, green: 0.84, blue: 0.76, alpha: 1).setFill()
    saucer.fill()

    image.unlockFocus()
    return image
}

for item in sizes {
    let pixels = item.points * item.scale
    let image = drawIcon(pixelSize: pixels)
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        fputs("Failed to encode \(item.name)\n", stderr)
        exit(1)
    }
    let url = URL(fileURLWithPath: outputDir).appendingPathComponent(item.name)
    try png.write(to: url)
}

print("Generated \(sizes.count) icon files in \(outputDir)")
