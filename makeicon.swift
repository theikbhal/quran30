import AppKit
try? FileManager.default.createDirectory(atPath: "AppIcon.iconset", withIntermediateDirectories: true)
let gold = NSColor(red: 0.93, green: 0.76, blue: 0.35, alpha: 1)
let green = NSColor(red: 0.03, green: 0.30, blue: 0.24, alpha: 1)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let k = CGFloat(px) / 1024
        func oval(_ x: CGFloat, _ y: CGFloat, _ d: CGFloat, _ c: NSColor) {
            c.setFill(); NSBezierPath(ovalIn: NSRect(x: x*k, y: y*k, width: d*k, height: d*k)).fill()
        }
        green.setFill()
        NSBezierPath(roundedRect: NSRect(x: 100*k, y: 100*k, width: 824*k, height: 824*k),
            xRadius: 185*k, yRadius: 185*k).fill()
        oval(232, 232, 560, gold)
        oval(340, 290, 500, green)
        ("٣٠" as NSString).draw(at: NSPoint(x: 480*k, y: 390*k), withAttributes: [
            .font: NSFont.boldSystemFont(ofSize: 210*k), .foregroundColor: gold])
        let name = "icon_\(base)x\(base)\(scale == 2 ? "@2x" : "").png"
        try! rep.representation(using: .png, properties: [:])!
            .write(to: URL(fileURLWithPath: "AppIcon.iconset/\(name)"))
    }
}
