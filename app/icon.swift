// Draws the app icon: the logo on a dark plate with a rust edge. Run from the repository root: swift app/icon.swift out.png
import AppKit
let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func rgb(_ r: Int, _ g: Int, _ b: Int) -> NSColor { NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1) }
let plate = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: plate, xRadius: 185, yRadius: 185)
NSGradient(starting: rgb(14, 13, 14), ending: rgb(52, 30, 28))!.draw(in: shape, angle: 90)
NSImage(contentsOfFile: "app/art/ui/logo.png")!.draw(in: plate.insetBy(dx: 120, dy: 120))
rgb(186, 82, 74).setStroke()
let edge = NSBezierPath(roundedRect: plate.insetBy(dx: 7, dy: 7), xRadius: 178, yRadius: 178)
edge.lineWidth = 14; edge.stroke()
NSGraphicsContext.current?.flushGraphics()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
