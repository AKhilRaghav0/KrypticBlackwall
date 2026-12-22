// Draws the app icon: a cracked red wall on black. Usage: swift icon.swift out.png
import AppKit
let size = 1024
let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
let tile = NSBezierPath(roundedRect: NSRect(x: 80, y: 80, width: 864, height: 864), xRadius: 190, yRadius: 190)
NSColor(red: 0.05, green: 0.02, blue: 0.03, alpha: 1).setFill(); tile.fill(); tile.addClip()
for row in 0..<7 {
    for column in -1..<5 {
        let x = 150 + CGFloat(column) * 200 + (row % 2 == 0 ? 0 : 100)
        let glow = 0.35 + CGFloat((row * 5 + column * 3 + 20) % 7) * 0.1
        NSColor(red: glow, green: 0.04, blue: 0.08, alpha: 1).setFill()
        NSRect(x: x, y: 190 + CGFloat(row) * 96, width: 180, height: 74).fill()
    }
}
let crack = NSBezierPath()
crack.move(to: NSPoint(x: 560, y: 960))
for point in [(470, 700), (580, 590), (430, 460), (540, 330), (450, 60)] { crack.line(to: NSPoint(x: point.0, y: point.1)) }
crack.lineWidth = 34; NSColor(red: 0.2, green: 0.95, blue: 1, alpha: 1).setStroke(); crack.stroke()
try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
