// Run from the project root with `swift Tools/MakeIcon.swift`.
import AppKit

private func color(_ rgb: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(rgb >> 16) / 255,
            green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}

private func rounded(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat,
                     _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: CGRect(x: x, y: y, width: width, height: height),
           cornerWidth: radius, cornerHeight: radius, transform: nil)
}

private func glint(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: -0.06, y: -0.93))
    for i in 0..<4 {
        let turn = CGAffineTransform(rotationAngle: CGFloat(i) * .pi / 2)
        path.addQuadCurve(to: CGPoint(x: 0.06, y: -0.93),
                          control: CGPoint(x: 0, y: -1.07), transform: turn)
        path.addCurve(to: CGPoint(x: 0.93, y: -0.06),
                      control1: CGPoint(x: 0.21, y: -0.29),
                      control2: CGPoint(x: 0.29, y: -0.21), transform: turn)
    }
    path.closeSubpath()
    var scale = CGAffineTransform(translationX: x, y: y).scaledBy(x: radius, y: radius)
    return path.copy(using: &scale)!
}

private func tileShape(inset: CGFloat = 0) -> CGPath {
    let path = CGMutablePath()
    let extent = 412 - inset
    path.move(to: CGPoint(x: 512, y: 512 - extent))
    for i in 0..<4 {
        let turn = CGAffineTransform(translationX: 512, y: 512).rotated(by: CGFloat(i) * .pi / 2)
        path.addLine(to: CGPoint(x: 184, y: -extent), transform: turn)
        path.addCurve(to: CGPoint(x: extent, y: -184),
                      control1: CGPoint(x: 336 - inset, y: -extent),
                      control2: CGPoint(x: extent, y: -336 + inset), transform: turn)
        path.addLine(to: CGPoint(x: extent, y: 0), transform: turn)
    }
    path.closeSubpath()
    return path
}

private let space = CGColorSpace(name: CGColorSpace.sRGB)!

private func render(_ size: Int) -> Data {
    let pixels = max(size, 256)
    func bitmap(_ width: Int) -> CGContext {
        CGContext(data: nil, width: width, height: width, bitsPerComponent: 8, bytesPerRow: 0,
                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    }

    let ctx = bitmap(pixels)
    let unit = CGFloat(pixels) / 1024
    let tiny = size <= 32
    ctx.translateBy(x: 0, y: CGFloat(pixels))
    ctx.scaleBy(x: unit, y: -unit)

    func gradient(_ path: CGPath, _ colors: [CGColor], dx: CGFloat = 0) {
        let bounds = path.boundingBoxOfPath
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.drawLinearGradient(gradient, start: CGPoint(x: bounds.midX - dx, y: bounds.minY),
                              end: CGPoint(x: bounds.midX + dx, y: bounds.maxY),
                              options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    func stroke(_ path: CGPath, _ ink: CGColor, _ width: CGFloat) {
        ctx.addPath(path)
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(width)
        ctx.strokePath()
    }

    func shadow(_ path: CGPath, _ ink: CGColor, _ dy: CGFloat, _ blur: CGFloat) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -dy * unit),
                      blur: blur * unit, color: ink)
        ctx.addPath(path)
        ctx.setFillColor(ink)
        ctx.fillPath()
        ctx.restoreGState()
    }

    let tile = tileShape()
    shadow(tile, color(0x002837, 0.43), 19, 34)
    gradient(tile, [color(0x9fffe3), color(0x2bedd2), color(0x00b9b5), color(0x008eae)], dx: 194)
    stroke(tile, color(0x036d7f, 0.18), 3)
    stroke(tileShape(inset: 4), color(0xeaffff, 0.34), 7)

    // The keyboard is drawn as a rim, a recessed face and raised keycaps.
    let base = rounded(192, 393, 640, 361, 78)
    shadow(base, color(0x003849, 0.57), 28, 37)
    gradient(base, [color(0x116075), color(0x001526)])
    let face = rounded(192, 389, 640, 347, 78)
    gradient(face, [color(0x154b60), color(0x092b42), color(0x092239)], dx: 62)
    stroke(face, color(0x00394d, 0.86), 4)
    stroke(rounded(196, 393, 632, 339, 74), color(0xbcffff, 0.23), 4)

    let columns = tiny ? 4 : 6
    let pitch: CGFloat = 552 / CGFloat(columns)
    let gap: CGFloat = tiny ? 35 : 23
    for row in 0..<3 {
        for column in 0..<columns {
            if row == 2 && column > 1 && column < columns - 1 { continue }
            let span = row == 2 && column == 1 ? columns - 2 : 1
            let x = 236 + pitch * CGFloat(column) + gap / 2
            let y = 432 + CGFloat(row) * 94
            let width = pitch * CGFloat(span) - gap
            let key = rounded(x, y, width, 64, 15)
            let edge = rounded(x, y, width, 71, 16)
            shadow(edge, color(0x000c1d, 0.72), 6, 9)
            gradient(edge, [color(0x91e1df), color(0x549da7)])
            gradient(key, [color(0xfcffff), color(0xbaf5ef)])
            stroke(key, color(0xffffff, 0.80), 2.5)
        }
    }

    func shine(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
        let star = glint(x, y, radius)
        shadow(star, color(0x007d88, 0.45), 7, 17)
        gradient(star, [color(0xffffff), color(0xffffff), color(0xd7fff9)])
        stroke(star, color(0xf8fffe), 2.5)
    }
    shine(tiny ? 650 : 696, 291, tiny ? 147 : 139)
    shine(tiny ? 434 : 521, 252, tiny ? 70 : 56)
    if !tiny { shine(823, 222, 34) }

    let output = bitmap(size)
    output.interpolationQuality = .high
    output.draw(ctx.makeImage()!, in: CGRect(x: 0, y: 0, width: size, height: size))
    return NSBitmapImageRep(cgImage: output.makeImage()!).representation(using: .png, properties: [:])!
}

// ICNS stores PNG renditions in chunks prefixed by type and total length.
private func chunk(_ type: String, _ data: Data) -> Data {
    let length = UInt32(8 + data.count).bigEndian
    return Data(type.utf8) + withUnsafeBytes(of: length) { Data($0) } + data
}

let sizes = [(16, "icp4", "ic11"), (32, "icp5", "ic12"), (128, "ic07", "ic13"),
             (256, "ic08", "ic14"), (512, "ic09", "ic10")]
var payload = Data()
for (points, normal, retina) in sizes {
    payload += chunk(normal, render(points))
    payload += chunk(retina, render(points * 2))
}
try FileManager.default.createDirectory(atPath: "Assets", withIntermediateDirectories: true)
try chunk("icns", payload).write(to: URL(fileURLWithPath: "Assets/AppIcon.icns"), options: .atomic)
if let preview = CommandLine.arguments.dropFirst().first {
    try render(512).write(to: URL(fileURLWithPath: preview))
}
