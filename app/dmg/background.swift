// Draws the installer window background. Usage: swift background.swift out.png scale
import AppKit
let width: CGFloat = 660, height: CGFloat = 440
let scale = CGFloat(Double(CommandLine.arguments[2])!)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale), bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: width, height: height)
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let yellow = NSColor(srgbRed: 0.988, green: 0.933, blue: 0.04, alpha: 1), black = NSColor(srgbRed: 0.04, green: 0.04, blue: 0.05, alpha: 1)
let cyan = NSColor(srgbRed: 0.0, green: 0.90, blue: 0.95, alpha: 1), red = NSColor(srgbRed: 1.0, green: 0.0, blue: 0.24, alpha: 1)

// All coordinates below are measured from the top-left, like Finder's.
func poly(_ points: [(CGFloat, CGFloat)], _ color: NSColor) {
    let path = NSBezierPath()
    path.move(to: NSPoint(x: points[0].0, y: height - points[0].1))
    for p in points.dropFirst() { path.line(to: NSPoint(x: p.0, y: height - p.1)) }
    path.close(); color.setFill(); path.fill()
}
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor) { poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], color) }
func text(_ s: String, _ size: CGFloat, _ color: NSColor, _ x: CGFloat, _ top: CGFloat, kern: CGFloat = 0, mono: Bool = false) {
    let font = mono ? NSFont.monospacedSystemFont(ofSize: size, weight: .bold) : NSFont.systemFont(ofSize: size, weight: .black, width: .condensed)
    NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .kern: kern, .obliqueness: mono ? 0 : 0.18])
        .draw(at: NSPoint(x: x, y: height - top - font.ascender + font.descender))
}

box(0, 0, width, height, yellow)

// Title with a colour split.
for (dx, color) in [(CGFloat(-3), cyan), (3, red), (0, black)] { text("KRYPTIC BLACKWALL", 52, color, 30 + dx, 24, kern: 0.5) }
box(30, 90, 388, 5, black); box(424, 90, 12, 5, black); box(442, 90, 6, 5, red)
text("SAVE EDITOR  //  CYBERPUNK 2077", 11, black, 30, 102, kern: 2, mono: true)

// Corner tag and barcode.
poly([(486, 0), (660, 0), (660, 62), (506, 62), (486, 42)], black)
text("NETWATCH: DENIED", 10, yellow, 514, 12, kern: 1.5, mono: true)
text("UNOFFICIAL BUILD", 10, cyan, 514, 28, kern: 1.5, mono: true)
var bx: CGFloat = 514
for (i, w) in [3, 1, 2, 5, 1, 1, 4, 2, 1, 3, 1, 6, 2, 1, 3, 2, 1, 4].enumerated() { if i % 2 == 0 { box(bx, 47, CGFloat(w) * 1.6, 9, yellow) }; bx += CGFloat(w) * 1.6 + 1 }

// Brackets around the two icon positions (icons are centred at y = 230).
for cx in [CGFloat(170), 490] {
    let l = cx - 88, r = cx + 88, t: CGFloat = 142, b: CGFloat = 330, n: CGFloat = 30
    box(l, t, n, 4, black); box(l, t, 4, n, black); box(r - n, t, n, 4, black); box(r - 4, t, 4, n, black)
    box(l, b - 4, n, 4, black); box(l, b - n, 4, n, black); poly([(r, b - n), (r, b - 12), (r - 12, b), (r - n, b), (r - n, b - 4), (r - 14, b - 4), (r - 4, b - 14), (r - 4, b - n)], black)
}
text("01 // THE APP", 9, black, 84, 128, kern: 1.5, mono: true)
text("02 // DROP HERE", 9, black, 404, 128, kern: 1.5, mono: true)

// Arrow.
for (i, x) in [CGFloat(284), 320, 356].enumerated() {
    poly([(x, 208), (x + 14, 208), (x + 34, 230), (x + 14, 252), (x, 252), (x + 20, 230)], i == 2 ? red : black)
}

// Foot: instruction bar and hazard stripes.
poly([(0, 356), (424, 356), (448, 380), (660, 380), (660, 440), (0, 440)], black)
text("DRAG INTO APPLICATIONS", 27, yellow, 30, 372, kern: 0.5)
text(">_ JACK IN. BREACH THE WALL.", 10, cyan, 31, 409, kern: 1.5, mono: true)
NSBezierPath(rect: NSRect(x: 470, y: height - 440, width: 190, height: 46)).setClip()
for i in 0..<12 { let x = 462 + CGFloat(i) * 22; poly([(x, 440), (x + 11, 440), (x + 45, 394), (x + 34, 394)], yellow) }
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
