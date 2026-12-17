import AppKit

// Matches Super Fast Text's original code-drawn tile and palette.
let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
func render(_ size: Int, as name: String) throws {
    let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let scale = CGFloat(size) / 1024
        ctx.scaleBy(x: scale, y: scale)
        let ink = CGColor(red: 0.15, green: 0.22, blue: 0.24, alpha: 1)
        let teal = CGColor(red: 0.64, green: 0.83, blue: 0.80, alpha: 1)
        let yellow = CGColor(red: 1, green: 0.94, blue: 0.76, alpha: 1)
        ctx.translateBy(x: 512, y: 512)
        ctx.rotate(by: .pi / 40)
        ctx.translateBy(x: -512, y: -512)
        let face = CGPath(roundedRect: CGRect(x: 112, y: 145, width: 770, height: 770), cornerWidth: 172, cornerHeight: 172, transform: nil)
        var depth = CGAffineTransform(translationX: 38, y: -46)
        if let base = face.copy(using: &depth) {
            ctx.addPath(base); ctx.setFillColor(teal); ctx.setStrokeColor(ink)
            ctx.setLineWidth(22); ctx.drawPath(using: .fillStroke)
        }
        ctx.addPath(face); ctx.setFillColor(yellow); ctx.setStrokeColor(ink)
        ctx.setLineWidth(22); ctx.drawPath(using: .fillStroke)
        ctx.translateBy(x: -4, y: 12)
        ctx.setFillColor(ink)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 254, y: 332, width: 515, height: 348), cornerWidth: 57, cornerHeight: 57, transform: nil)); ctx.fillPath()
        let top = CGMutablePath()
        top.move(to: CGPoint(x: 375, y: 655)); top.addLine(to: CGPoint(x: 415, y: 730))
        top.addLine(to: CGPoint(x: 583, y: 730)); top.addLine(to: CGPoint(x: 626, y: 655)); top.closeSubpath()
        ctx.addPath(top); ctx.fillPath()
        ctx.addPath(CGPath(roundedRect: CGRect(x: 284, y: 676, width: 69, height: 30), cornerWidth: 10, cornerHeight: 10, transform: nil)); ctx.fillPath()
        ctx.setFillColor(yellow); ctx.fillEllipse(in: CGRect(x: 393, y: 385, width: 238, height: 238))
        ctx.setFillColor(ink); ctx.fillEllipse(in: CGRect(x: 421, y: 413, width: 182, height: 182))
        ctx.setFillColor(teal); ctx.fillEllipse(in: CGRect(x: 454, y: 446, width: 116, height: 116))
        ctx.setFillColor(yellow); ctx.fillEllipse(in: CGRect(x: 475, y: 511, width: 32, height: 32))
        ctx.addPath(CGPath(roundedRect: CGRect(x: 674, y: 605, width: 53, height: 28), cornerWidth: 8, cornerHeight: 8, transform: nil)); ctx.fillPath()
        return true
    }
    var rect = CGRect(x: 0, y: 0, width: size, height: size)
    guard let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil),
          let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    try data.write(to: folder.appendingPathComponent(name))
}
for size in [16, 32, 128, 256, 512] {
    try render(size, as: "icon_\(size)x\(size).png")
    try render(2 * size, as: "icon_\(size)x\(size)@2x.png")
}
