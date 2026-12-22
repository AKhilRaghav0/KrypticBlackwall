// Cuts the rounded tile out of the artwork so the icon corners are transparent. Usage: swift icon.swift in.png out.png
import AppKit
let source = NSImage(contentsOfFile: CommandLine.arguments[1])!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
// The tile inside the 1254 px artwork.
let tile = source.cropping(to: CGRect(x: 66, y: 74, width: 1110, height: 1106))!
let out = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let context = NSGraphicsContext(bitmapImageRep: out)!.cgContext
let frame = CGRect(x: 100, y: 100, width: 824, height: 824)
context.addPath(CGPath(roundedRect: frame, cornerWidth: 190, cornerHeight: 190, transform: nil))
context.clip()
context.draw(tile, in: frame)
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
