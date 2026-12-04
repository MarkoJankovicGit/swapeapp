// Crops a grid sheet into separate transparent PNGs and writes them into the asset catalog.
// Usage: swift tools/crop-sheet.swift <sheet.png> <cols> <rows> <name1,name2,...> <Assets.xcassets>
// Paper-colored pixels become transparent (soft edge); each cell is trimmed to its content.
import AppKit
import CoreGraphics

let a = CommandLine.arguments
let src = NSImage(contentsOfFile: a[1])!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
let cols = Int(a[2])!, rows = Int(a[3])!
let names = a[4].split(separator: ",").map(String.init)
let assets = a[5]

let W = src.width, H = src.height
let space = CGColorSpaceCreateDeviceRGB()
var px = [UInt8](repeating: 0, count: W * H * 4)
let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(src, in: CGRect(x: 0, y: 0, width: W, height: H))

// Paper color: sample the top-left corner.
let pr = Double(px[0]), pg = Double(px[1]), pb = Double(px[2])

let cw = W / cols, ch = H / rows
let OPAQUE = ProcessInfo.processInfo.environment["OPAQUE"] == "1"
for (i, name) in names.enumerated() where i < cols * rows {
    let cx = (i % cols) * cw, cy = (i / cols) * ch  // memory rows go top to bottom
    var out = [UInt8](repeating: 0, count: cw * ch * 4)
    var minX = cw, minY = ch, maxX = 0, maxY = 0
    for y in 0..<ch {
        for x in 0..<cw {
            let s = ((cy + y) * W + (cx + x)) * 4
            let r = Double(px[s]), g = Double(px[s + 1]), b = Double(px[s + 2])
            let dist = max(abs(r - pr), abs(g - pg), abs(b - pb))
            // 0 distance = paper (transparent), 40+ = full ink; in between = soft edge.
            let ink = min(1, max(0, (dist - 10) / 30))
            let alpha = OPAQUE ? 1 : ink
            let d = (y * cw + x) * 4
            if alpha > 0 {
                // un-mix the paper so edges stay clean on any background
                func unmix(_ c: Double, _ p: Double) -> UInt8 { UInt8(max(0, min(255, (c - p * (1 - alpha)) / alpha)) * alpha) }
                out[d] = unmix(r, pr); out[d + 1] = unmix(g, pg); out[d + 2] = unmix(b, pb)
                out[d + 3] = UInt8(alpha * 255)
                if ink > 0.5 && x > 8 && y > 8 && x < cw - 8 && y < ch - 8 {
                    minX = min(minX, x); minY = min(minY, y); maxX = max(maxX, x); maxY = max(maxY, y)
                }
            }
        }
    }
    guard maxX > minX, maxY > minY else { print("empty cell \(name)"); continue }
    let pad = 14
    let rx = max(0, minX - pad), ry = max(0, minY - pad)
    let rw = min(cw - rx, maxX - minX + 2 * pad), rh = min(ch - ry, maxY - minY + 2 * pad)
    let cell = CGContext(data: &out, width: cw, height: ch, bitsPerComponent: 8, bytesPerRow: cw * 4, space: space,
                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
    let cropped = cell.cropping(to: CGRect(x: rx, y: ry, width: rw, height: rh))!
    let png = NSBitmapImageRep(cgImage: cropped).representation(using: .png, properties: [:])!
    let dir = "\(assets)/\(name).imageset"
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    try! png.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    let json = #"{ "images" : [ { "filename" : "\#(name).png", "idiom" : "universal", "scale" : "3x" } ], "info" : { "author" : "xcode", "version" : 1 } }"#
    try! json.write(toFile: "\(dir)/Contents.json", atomically: true, encoding: .utf8)
    print("wrote \(name) \(rw)x\(rh)")
}
