// Draws the Metadata Eraser logo and writes a 1024×1024 PNG.
// Usage: swift scripts/make-icon.swift assets/logo.png
import AppKit

let size: CGFloat = 1024
let output = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "logo.png")

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { _ in
    let ctx = NSGraphicsContext.current!.cgContext

    // Background squircle (macOS icon grid: 824 pt body, centred)
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let squircle = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 12), blur: 28, color: rgb(0x000000, 0.35).cgColor)
    rgb(0x161A33).setFill(); squircle.fill()
    ctx.restoreGState()
    squircle.addClip()
    NSGradient(colors: [rgb(0x2B3270), rgb(0x161A33)])!.draw(in: body, angle: 90)

    // Film frame
    let frame = CGRect(x: 232, y: 250, width: 560, height: 470)
    let film = NSBezierPath(roundedRect: frame, xRadius: 56, yRadius: 56)
    rgb(0xF4F5FA).setFill(); film.fill()

    // Sprocket holes (top and bottom rows)
    rgb(0x232858).setFill()
    for i in 0..<6 {
        let x = frame.minX + 52 + CGFloat(i) * 84
        NSBezierPath(roundedRect: CGRect(x: x, y: frame.minY + 26, width: 44, height: 34), xRadius: 9, yRadius: 9).fill()
        NSBezierPath(roundedRect: CGRect(x: x, y: frame.maxY - 60, width: 44, height: 34), xRadius: 9, yRadius: 9).fill()
    }

    // Metadata lines: solid on the left, wiped away towards the right
    let lines: [(y: CGFloat, width: CGFloat)] = [(380, 380), (460, 300), (540, 340)]
    for line in lines {
        let r = CGRect(x: frame.minX + 70, y: line.y, width: line.width, height: 40)
        ctx.saveGState()
        NSBezierPath(roundedRect: r, xRadius: 20, yRadius: 20).addClip()
        NSGradient(colorsAndLocations: (rgb(0x8C93C8), 0), (rgb(0x8C93C8), 0.35), (rgb(0x8C93C8, 0), 0.95))!
            .draw(in: r, angle: 0)
        ctx.restoreGState()
    }

    // Eraser, tilted, sitting on the lower-right of the frame
    ctx.saveGState()
    ctx.translateBy(x: 690, y: 640)
    ctx.rotate(by: -.pi / 5)
    let eraser = CGRect(x: -150, y: -78, width: 300, height: 156)
    ctx.setShadow(offset: CGSize(width: 0, height: 18), blur: 30, color: rgb(0x000000, 0.45).cgColor)
    rgb(0xFF5C7A).setFill()
    NSBezierPath(roundedRect: eraser, xRadius: 34, yRadius: 34).fill()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    // Sleeve
    let sleeve = NSBezierPath(roundedRect: CGRect(x: -10, y: -78, width: 160, height: 156), xRadius: 34, yRadius: 34)
    NSGradient(colors: [rgb(0x4FD1C5), rgb(0x2B9E95)])!.draw(in: sleeve, angle: 90)
    rgb(0xFFFFFF, 0.25).setFill()
    NSBezierPath(rect: CGRect(x: -10, y: -78, width: 14, height: 156)).fill()
    // Highlight on the rubber
    rgb(0xFFFFFF, 0.28).setFill()
    NSBezierPath(roundedRect: CGRect(x: -132, y: -62, width: 104, height: 22), xRadius: 11, yRadius: 11).fill()
    ctx.restoreGState()

    // Sparkles where the data was wiped
    func sparkle(_ c: CGPoint, _ r: CGFloat) {
        let p = NSBezierPath()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.curve(to: CGPoint(x: c.x + r, y: c.y), controlPoint1: CGPoint(x: c.x + r * 0.12, y: c.y - r * 0.12), controlPoint2: CGPoint(x: c.x + r * 0.12, y: c.y - r * 0.12))
        p.curve(to: CGPoint(x: c.x, y: c.y + r), controlPoint1: CGPoint(x: c.x + r * 0.12, y: c.y + r * 0.12), controlPoint2: CGPoint(x: c.x + r * 0.12, y: c.y + r * 0.12))
        p.curve(to: CGPoint(x: c.x - r, y: c.y), controlPoint1: CGPoint(x: c.x - r * 0.12, y: c.y + r * 0.12), controlPoint2: CGPoint(x: c.x - r * 0.12, y: c.y + r * 0.12))
        p.curve(to: CGPoint(x: c.x, y: c.y - r), controlPoint1: CGPoint(x: c.x - r * 0.12, y: c.y - r * 0.12), controlPoint2: CGPoint(x: c.x - r * 0.12, y: c.y - r * 0.12))
        p.fill()
    }
    rgb(0xFFD166).setFill()
    sparkle(CGPoint(x: 720, y: 360), 42)
    sparkle(CGPoint(x: 640, y: 440), 22)
    rgb(0xFFFFFF).setFill()
    sparkle(CGPoint(x: 800, y: 210), 30)
    return true
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
image.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
NSGraphicsContext.restoreGraphicsState()
try rep.representation(using: .png, properties: [:])!.write(to: output)
print("wrote \(output.path)")
