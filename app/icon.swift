// Draws the app icon: a black wall with a breach, on an acid-yellow plate. Usage: swift icon.swift out.png
import AppKit
let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let yellow = NSColor(srgbRed: 0.988, green: 0.933, blue: 0.04, alpha: 1), black = NSColor(srgbRed: 0.04, green: 0.04, blue: 0.05, alpha: 1)
let cyan = NSColor(srgbRed: 0.0, green: 0.90, blue: 0.95, alpha: 1), red = NSColor(srgbRed: 1.0, green: 0.0, blue: 0.24, alpha: 1)

func poly(_ points: [(CGFloat, CGFloat)], _ color: NSColor) {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: points[0].0, y: points[0].1))
    for p in points.dropFirst() { path.line(to: NSPoint(x: p.0, y: p.1)) }
    path.close(); color.setFill(); path.fill()
}
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor) { poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], color) }

NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).addClip()
box(0, 0, 1024, 1024, yellow)
// Hazard stripes along the foot.
for i in 0..<16 { let x = CGFloat(i) * 90 - 60; poly([(x, 100), (x + 46, 100), (x + 136, 190), (x + 90, 190)], black) }
box(0, 190, 1024, 14, black)

// Three courses of bricks; the breach is cut out of them afterwards.
func wall(_ dx: CGFloat, _ color: NSColor) {
    let rows: [(CGFloat, [(CGFloat, CGFloat)])] = [(646, [(214, 130), (378, 268), (680, 130)]), (494, [(214, 236), (484, 56), (574, 236)]),
                                                   (342, [(214, 130), (378, 268), (680, 130)])]
    for (y, bricks) in rows { for (x, w) in bricks { box(x + dx, y, w, 118, color) } }
    box(214 + dx, 764, 120, 58, color); box(452 + dx, 764, 120, 58, color); box(690 + dx, 764, 120, 58, color)
}
wall(-16, cyan); wall(16, red); wall(0, black)
let bolt: [(CGFloat, CGFloat)] = [(610, 822), (424, 540), (524, 540), (410, 342), (650, 604), (540, 604), (682, 822)]
poly(bolt.map { ($0.0 - 22, $0.1) }, cyan); poly(bolt.map { ($0.0 + 22, $0.1) }, red); poly(bolt, yellow)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
