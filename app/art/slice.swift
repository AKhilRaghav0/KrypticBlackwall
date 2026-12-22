// Cuts the generated logo and icon sheet (on black) into transparent pieces the app loads.
// Run from the repository root: swift app/art/slice.swift
import AppKit

func pixels(_ path: String) -> (Int, Int, [UInt8]) {
    let image = NSImage(contentsOfFile: path)!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    let w = image.width, h = image.height
    var data = [UInt8](repeating: 0, count: w * h * 4)
    let context = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    return (w, h, data)
}

/// Black turns see-through: on black, a pixel is already its colour premultiplied by its coverage.
func save(_ source: (Int, Int, [UInt8]), cell: CGRect, side: Int, white: Bool, to path: String) {
    let (w, _, data) = source
    var minX = Int(cell.maxX), minY = Int(cell.maxY), maxX = 0, maxY = 0
    var out = [UInt8](repeating: 0, count: data.count)
    for y in Int(cell.minY)..<Int(cell.maxY) {
        for x in Int(cell.minX)..<Int(cell.maxX) {
            let i = (y * w + x) * 4
            let peak = Int(max(data[i], data[i + 1], data[i + 2]))
            // The icons are pure white, the logo's colours peak near 200, so scale each to full cover.
            var alpha = min(255, max(0, (peak - 20) * 255 / (white ? 200 : 150)))
            if alpha < 8 { alpha = 0 }
            for c in 0..<3 { out[i + c] = white ? UInt8(alpha) : UInt8(min(Int(data[i + c]), alpha)) }
            out[i + 3] = UInt8(alpha)
            if alpha > 40 { minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y) }
        }
    }
    let h = out.count / 4 / w
    let full = CGContext(data: &out, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
    let art = full.cropping(to: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1))!
    let target = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                           space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    target.interpolationQuality = .high
    let scale = CGFloat(side) / CGFloat(max(art.width, art.height))
    let size = CGSize(width: CGFloat(art.width) * scale, height: CGFloat(art.height) * scale)
    target.draw(art, in: CGRect(x: (CGFloat(side) - size.width) / 2, y: (CGFloat(side) - size.height) / 2, width: size.width, height: size.height))
    let png = NSBitmapImageRep(cgImage: target.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: path))
}

try! FileManager.default.createDirectory(atPath: "app/art/ui", withIntermediateDirectories: true)
let logo = pixels("app/art/logo-source.png")
save(logo, cell: CGRect(x: 0, y: 0, width: logo.0, height: logo.1), side: 640, white: false, to: "app/art/ui/logo.png")
let sheet = pixels("app/art/icons-source.png")
let names = ["overview", "character", "cyberware", "cyberdeck", "inventory", "world", "saves", "settings"]
for (i, name) in names.enumerated() {
    let cw = sheet.0 / 4, ch = sheet.1 / 2
    save(sheet, cell: CGRect(x: (i % 4) * cw, y: (i / 4) * ch, width: cw, height: ch), side: 96, white: true, to: "app/art/ui/icon-\(name).png")
}
