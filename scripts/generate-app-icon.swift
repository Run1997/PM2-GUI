import AppKit

struct Palette {
    static let top = NSColor(calibratedRed: 0.53, green: 0.93, blue: 0.63, alpha: 1.0)
    static let bottom = NSColor(calibratedRed: 0.05, green: 0.61, blue: 0.31, alpha: 1.0)
    static let highlight = NSColor(calibratedWhite: 1.0, alpha: 0.16)
    static let glyph = NSColor(calibratedWhite: 1.0, alpha: 0.94)
    static let glyphSoft = NSColor(calibratedWhite: 1.0, alpha: 0.20)
    static let shadow = NSColor(calibratedRed: 0.02, green: 0.24, blue: 0.12, alpha: 0.18)
}

guard CommandLine.arguments.count == 3 else {
    fputs("Usage: generate-app-icon.swift <output-png> <size>\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
guard let size = Double(CommandLine.arguments[2]), size > 0 else {
    fputs("Size must be a positive number.\n", stderr)
    exit(1)
}

let canvasSize = NSSize(width: size, height: size)
let inset = size * 0.09
let tileRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let tileRadius = size * 0.19
let glyphWidth = tileRect.width * 0.48
let glyphHeight = tileRect.height * 0.34
let glyphRect = NSRect(
    x: tileRect.midX - glyphWidth / 2,
    y: tileRect.midY - glyphHeight / 2,
    width: glyphWidth,
    height: glyphHeight
)

guard
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size),
        pixelsHigh: Int(size),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )
else {
    fputs("Failed to create bitmap.\n", stderr)
    exit(1)
}

bitmap.size = canvasSize

NSGraphicsContext.saveGraphicsState()
guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fputs("Failed to create graphics context.\n", stderr)
    exit(1)
}

NSGraphicsContext.current = context
context.cgContext.setShouldAntialias(true)
context.cgContext.setAllowsAntialiasing(true)

NSColor.clear.setFill()
NSBezierPath(rect: NSRect(origin: .zero, size: canvasSize)).fill()

let shadowPath = NSBezierPath(roundedRect: tileRect.offsetBy(dx: 0, dy: -size * 0.01), xRadius: tileRadius, yRadius: tileRadius)
context.cgContext.saveGState()
context.cgContext.setShadow(offset: CGSize(width: 0, height: -size * 0.018), blur: size * 0.04, color: Palette.shadow.cgColor)
Palette.shadow.setFill()
shadowPath.fill()
context.cgContext.restoreGState()

let tilePath = NSBezierPath(roundedRect: tileRect, xRadius: tileRadius, yRadius: tileRadius)
tilePath.addClip()

let tileGradient = NSGradient(colors: [Palette.top, Palette.bottom])!
tileGradient.draw(in: tileRect, angle: -90)

let highlightRect = NSRect(
    x: tileRect.minX + tileRect.width * 0.08,
    y: tileRect.midY + tileRect.height * 0.14,
    width: tileRect.width * 0.84,
    height: tileRect.height * 0.30
)
let highlightPath = NSBezierPath(roundedRect: highlightRect, xRadius: tileRadius * 0.5, yRadius: tileRadius * 0.5)
Palette.highlight.setFill()
highlightPath.fill()

let glyphLineWidth = size * 0.048
let glyphRadius = glyphLineWidth * 0.5
let topY = glyphRect.maxY - glyphHeight * 0.24
let bottomY = glyphRect.minY + glyphHeight * 0.24
let leftX = glyphRect.minX + glyphWidth * 0.06
let rightX = glyphRect.maxX - glyphWidth * 0.06
let nodeRadius = size * 0.043
let centerNodeRadius = size * 0.03

let topLine = NSBezierPath()
topLine.lineWidth = glyphLineWidth
topLine.lineCapStyle = .round
topLine.move(to: NSPoint(x: leftX, y: topY))
topLine.line(to: NSPoint(x: rightX, y: topY))
Palette.glyph.setStroke()
topLine.stroke()

let bottomLine = NSBezierPath()
bottomLine.lineWidth = glyphLineWidth
bottomLine.lineCapStyle = .round
bottomLine.move(to: NSPoint(x: leftX, y: bottomY))
bottomLine.line(to: NSPoint(x: rightX, y: bottomY))
bottomLine.stroke()

let centerX = glyphRect.midX
let connector = NSBezierPath()
connector.lineWidth = glyphLineWidth * 0.88
connector.lineCapStyle = .round
connector.move(to: NSPoint(x: centerX, y: topY - glyphRadius))
connector.line(to: NSPoint(x: centerX, y: bottomY + glyphRadius))
connector.stroke()

for originY in [topY, bottomY] {
    let nodeRect = NSRect(x: leftX - nodeRadius, y: originY - nodeRadius, width: nodeRadius * 2, height: nodeRadius * 2)
    let nodePath = NSBezierPath(ovalIn: nodeRect)
    Palette.glyph.setFill()
    nodePath.fill()
}

let centerNodeRect = NSRect(
    x: centerX - centerNodeRadius,
    y: glyphRect.midY - centerNodeRadius,
    width: centerNodeRadius * 2,
    height: centerNodeRadius * 2
)
let centerNodePath = NSBezierPath(ovalIn: centerNodeRect)
Palette.glyph.setFill()
centerNodePath.fill()

let softNodeRect = NSRect(
    x: rightX - nodeRadius * 0.8,
    y: glyphRect.midY - nodeRadius * 0.8,
    width: nodeRadius * 1.6,
    height: nodeRadius * 1.6
)
let softNodePath = NSBezierPath(ovalIn: softNodeRect)
Palette.glyphSoft.setFill()
softNodePath.fill()

NSGraphicsContext.restoreGraphicsState()

guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode PNG.\n", stderr)
    exit(1)
}

do {
    try pngData.write(to: outputURL)
} catch {
    fputs("Failed to write PNG: \(error)\n", stderr)
    exit(1)
}
