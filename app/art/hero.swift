// Draws the header art: a broken wall of dark slabs with light in the cracks. Usage: swift hero.swift out.png
import AppKit
let width = 1800, height = 760
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: a) }
let back = rgb(0.055, 0.039, 0.047)
back.setFill(); NSRect(x: 0, y: 0, width: width, height: height).fill()

// A fixed seed, so the same picture comes out every time.
var seed: UInt64 = 2077
func random(_ low: CGFloat, _ high: CGFloat) -> CGFloat {
    seed = seed &* 6364136223846793005 &+ 1442695040888963407
    return low + CGFloat(seed >> 40) / CGFloat(1 << 24) * (high - low)
}

// Jittered points; neighbouring ones make the facets.
let columns = 17, rows = 9, step: CGFloat = 120
let points = (0...rows).map { row in (0...columns).map { column in
    NSPoint(x: CGFloat(column) * step - 100 + random(-46, 46), y: CGFloat(row) * step - 120 + random(-46, 46)) } }

/// The wall fills the upper right, above a slanting edge.
func presence(_ p: NSPoint) -> CGFloat { min(max((p.x - 700) / 520 + (p.y - 380) / 430, 0), 1) }
func crackDistance(_ p: NSPoint) -> CGFloat {
    let path: [NSPoint] = [NSPoint(x: 760, y: 130), NSPoint(x: 1010, y: 300), NSPoint(x: 1090, y: 460), NSPoint(x: 1330, y: 520), NSPoint(x: 1430, y: 760)]
    let branch: [NSPoint] = [NSPoint(x: 1090, y: 460), NSPoint(x: 1010, y: 640), NSPoint(x: 1060, y: 780)]
    return [path, branch].flatMap { line in zip(line, line.dropFirst()).map { a, b in
        let d = NSPoint(x: b.x - a.x, y: b.y - a.y)
        let t = min(max(((p.x - a.x) * d.x + (p.y - a.y) * d.y) / (d.x * d.x + d.y * d.y), 0), 1)
        return hypot(p.x - a.x - t * d.x, p.y - a.y - t * d.y) } }.min()!
}

for row in 0..<rows { for column in 0..<columns {
    let a = points[row][column], b = points[row][column + 1], c = points[row + 1][column + 1], d = points[row + 1][column]
    for triangle in (row + column) % 2 == 0 ? [[a, b, c], [a, c, d]] : [[a, b, d], [b, c, d]] {
        let centre = NSPoint(x: (triangle[0].x + triangle[1].x + triangle[2].x) / 3, y: (triangle[0].y + triangle[1].y + triangle[2].y) / 3)
        let amount = presence(centre) * random(0.8, 1.15)
        if amount < 0.06 { continue }
        let near = max(0, 1 - crackDistance(centre) / 190)
        // Slabs pull away from the crack, which opens the gaps the light comes through.
        let shrink = 0.015 + near * near * 0.2
        let face = NSBezierPath()
        for (i, p) in triangle.enumerated() {
            let q = NSPoint(x: p.x + (centre.x - p.x) * shrink, y: p.y + (centre.y - p.y) * shrink)
            if i == 0 { face.move(to: q) } else { face.line(to: q) }
        }
        face.close()
        if near > 0.05 {
            NSGraphicsContext.saveGraphicsState()
            let glow = NSShadow(); glow.shadowColor = rgb(1, 0.1, 0.12, near * amount); glow.shadowBlurRadius = 46 * near; glow.set()
            rgb(0.9, 0.07, 0.1, near * amount).setFill(); face.fill()
            NSGraphicsContext.restoreGraphicsState()
        }
        let light = random(0.05, 0.2)
        NSGradient(starting: rgb(light * 0.62 + near * 0.16, light * 0.6, light * 0.68),
                   ending: rgb(light * 1.5 + near * 0.3, light * 1.3, light * 1.4))!.draw(in: face, angle: random(20, 160))
        // Cover the slab with the background where the wall thins out.
        back.withAlphaComponent(1 - min(amount, 1)).setFill(); face.fill()
        rgb(1, 0.55 - near * 0.35, 0.5 - near * 0.3, (0.04 + near * 0.6) * amount).setStroke(); face.lineWidth = 1 + near * 1.6; face.stroke()
    }
} }
// Embers.
for _ in 0..<150 {
    let p = NSPoint(x: random(650, 1750), y: random(80, 740)), size = random(1.5, 4.5)
    let strength = max(0, 1 - crackDistance(p) / 260)
    rgb(1, random(0.2, 0.5), 0.15, strength).setFill(); NSBezierPath(ovalIn: NSRect(x: p.x, y: p.y, width: size, height: size)).fill()
}
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
