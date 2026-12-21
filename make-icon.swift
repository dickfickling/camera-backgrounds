import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func fill(_ rect: NSRect, radius: CGFloat, _ top: Int, _ bottom: Int) {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    NSGradient(starting: color(bottom), ending: color(top))!.draw(in: path, angle: 90)
}

func drawIcon() {
    fill(NSRect(x: 100, y: 100, width: 824, height: 824), radius: 185, 0x5B6CFF, 0x2A1F8F)
    fill(NSRect(x: 290, y: 640, width: 444, height: 120), radius: 40, 0x9AA6FF, 0x8290FF)
    fill(NSRect(x: 250, y: 580, width: 524, height: 130), radius: 46, 0xC9D0FF, 0xB4BDFF)

    let photo = NSRect(x: 205, y: 260, width: 614, height: 390)
    fill(photo, radius: 56, 0xFFD08A, 0xFF7E6B)
    NSBezierPath(roundedRect: photo, xRadius: 56, yRadius: 56).addClip()

    color(0xFFF4D6).setFill()
    NSBezierPath(ovalIn: NSRect(x: 660, y: 500, width: 90, height: 90)).fill()

    let hills = NSBezierPath()
    hills.move(to: NSPoint(x: 205, y: 260))
    for point in [(205, 390), (330, 500), (430, 410), (620, 470), (720, 400), (819, 460), (819, 260)] {
        hills.line(to: NSPoint(x: point.0, y: point.1))
    }
    color(0xC2475E).setFill()
    hills.fill()

    color(0x2A1F8F).setFill()
    NSBezierPath(ovalIn: NSRect(x: 432, y: 400, width: 160, height: 176)).fill()
    NSBezierPath(roundedRect: NSRect(x: 352, y: 130, width: 320, height: 250), xRadius: 125, yRadius: 125).fill()
}

let iconset = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        drawIcon()
        let suffix = scale == 2 ? "@2x" : ""
        let file = iconset.appending(path: "icon_\(points)x\(points)\(suffix).png")
        try bitmap.representation(using: .png, properties: [:])!.write(to: file)
    }
}
