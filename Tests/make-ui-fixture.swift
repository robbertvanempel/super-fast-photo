import AppKit

// Disposable synthetic images for checking gestures without touching personal photos.
let folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads/Super Fast Photo — test", isDirectory: true)
guard !FileManager.default.fileExists(atPath: folder.path) else { fatalError("Test folder already exists") }
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
for index in 1...3 {
    let image = NSImage(size: NSSize(width: 1500, height: 1000), flipped: false) { rect in
        let skies: [NSColor] = [.init(srgbRed: 0.65, green: 0.82, blue: 0.9, alpha: 1), .init(srgbRed: 0.94, green: 0.75, blue: 0.65, alpha: 1), .init(srgbRed: 0.77, green: 0.78, blue: 0.9, alpha: 1)]
        skies[index - 1].setFill(); rect.fill()
        NSColor(srgbRed: 0.98, green: 0.93, blue: 0.72, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 1010, y: 635, width: 180, height: 180)).fill()
        let hill = NSBezierPath()
        hill.move(to: NSPoint(x: 0, y: 0)); hill.line(to: NSPoint(x: 0, y: 400))
        hill.curve(to: NSPoint(x: 1500, y: 350), controlPoint1: NSPoint(x: 500, y: 750), controlPoint2: NSPoint(x: 900, y: 100))
        hill.line(to: NSPoint(x: 1500, y: 0)); hill.close()
        NSColor(srgbRed: 0.28, green: 0.52, blue: 0.48, alpha: 1).setFill(); hill.fill()
        let text = "TEST PHOTO 0\(index)" as NSString
        text.draw(at: NSPoint(x: 85, y: 80), withAttributes: [.font: NSFont.systemFont(ofSize: 50, weight: .bold), .foregroundColor: NSColor.white])
        return true
    }
    var rect = NSRect(x: 0, y: 0, width: 1500, height: 1000)
    let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil)!
    let data = NSBitmapImageRep(cgImage: cg).representation(using: .jpeg, properties: [.compressionFactor: 0.9])!
    try data.write(to: folder.appendingPathComponent("Test photo 0\(index).jpg"))
}
print(folder.path)
