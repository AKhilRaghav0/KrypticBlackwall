// The README header: logo and name on black. Run from the repository root: swift app/art/readme-banner.swift
import AppKit
let w = 1800, h = 480
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func rgb(_ r: Int, _ g: Int, _ b: Int) -> NSColor { NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1) }
rgb(11, 11, 11).setFill(); NSRect(x: 0, y: 0, width: w, height: h).fill()
let plate = NSRect(x: 40, y: 40, width: 400, height: 400)
rgb(28, 24, 24).setFill(); NSBezierPath(roundedRect: plate, xRadius: 56, yRadius: 56).fill()
NSImage(contentsOfFile: "app/art/ui/logo.png")!.draw(in: plate.insetBy(dx: 50, dy: 50))
let card = NSRect(x: 470, y: 40, width: 1290, height: 400)
rgb(224, 161, 94).setFill(); NSBezierPath(roundedRect: card, xRadius: 56, yRadius: 56).fill()
let ink = rgb(22, 22, 22)
func text(_ s: String, _ size: CGFloat, _ weight: NSFont.Weight, _ x: CGFloat, _ y: CGFloat) {
    let font = NSFont.systemFont(ofSize: size, weight: weight, width: .expanded)
    s.draw(at: NSPoint(x: x, y: y), withAttributes: [.font: font, .foregroundColor: ink])
}
text("KRYPTIC", 108, .heavy, 530, 268)
text("BLACKWALL", 108, .heavy, 530, 150)
ink.setFill(); NSRect(x: 536, y: 132, width: 1160, height: 4).fill()
text("Cyberpunk 2077 save editor for macOS", 34, .medium, 536, 68)
var x: CGFloat = 1540
for bar in [4, 2, 7, 2, 2, 9, 4, 2, 7, 4, 2, 2, 7, 2, 4, 9, 2, 4] as [CGFloat] { NSRect(x: x, y: 66, width: bar, height: 46).fill(); x += bar + 3 }
NSGraphicsContext.current?.flushGraphics()
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!.write(to: URL(fileURLWithPath: "docs/banner.jpg"))
