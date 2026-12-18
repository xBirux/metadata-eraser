// Draws the DMG window background (640×400 pt) at 1x and 2x.
// Usage: swift scripts/make-dmg-background.swift <out-dir>
import AppKit

let outDir = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let width: CGFloat = 640, height: CGFloat = 400

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func draw() {
    let bounds = CGRect(x: 0, y: 0, width: width, height: height)

    // Light canvas so Finder's black icon labels stay readable
    NSGradient(colors: [rgb(0xF7F8FC), rgb(0xE9EBF6)])!.draw(in: bounds, angle: 90)

    // Navy header band with brand title
    let band = CGRect(x: 0, y: 0, width: width, height: 92)
    NSGradient(colors: [rgb(0x2B3270), rgb(0x161A33)])!.draw(in: band, angle: 90)
    rgb(0xFF5C7A).setFill(); NSBezierPath(rect: CGRect(x: 0, y: 92, width: width, height: 4)).fill()
    rgb(0x4FD1C5).setFill(); NSBezierPath(rect: CGRect(x: width * 0.62, y: 92, width: width * 0.38, height: 4)).fill()

    let title = NSAttributedString(string: "Metadata Eraser", attributes: [
        .font: NSFont.systemFont(ofSize: 30, weight: .bold), .foregroundColor: NSColor.white,
    ])
    title.draw(at: CGPoint(x: 32, y: 18))
    let tagline = NSAttributedString(string: "Limpia los metadatos de tus vídeos, sin recodificar", attributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: rgb(0xB9BEE6),
    ])
    tagline.draw(at: CGPoint(x: 33, y: 58))

    // Arrow from the app (x≈170) to Applications (x≈470), icons centred at y≈225
    let arrow = NSBezierPath()
    arrow.lineWidth = 8
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.move(to: CGPoint(x: 262, y: 225)); arrow.line(to: CGPoint(x: 372, y: 225))
    arrow.move(to: CGPoint(x: 350, y: 203)); arrow.line(to: CGPoint(x: 374, y: 225)); arrow.line(to: CGPoint(x: 350, y: 247))
    rgb(0xFF5C7A).setStroke(); arrow.stroke()

    // Footer hint
    let hint = NSAttributedString(string: "Arrastra Metadata Eraser a la carpeta Aplicaciones", attributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: rgb(0x2B3270),
    ])
    let hintSize = hint.size()
    hint.draw(at: CGPoint(x: (width - hintSize.width) / 2, y: 348))
}

for scale in [1, 2] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width) * scale, pixelsHigh: Int(height) * scale,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: width, height: height)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let flip = NSAffineTransform()
    flip.translateX(by: 0, yBy: height); flip.scaleX(by: 1, yBy: -1); flip.concat()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: NSGraphicsContext.current!.cgContext, flipped: true)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    let name = scale == 1 ? "background.png" : "background@2x.png"
    try rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(name))
}
print("wrote backgrounds to \(outDir.path)")
