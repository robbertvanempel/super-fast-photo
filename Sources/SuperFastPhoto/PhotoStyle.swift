import AppKit
import SwiftUI
import CoreText

enum LibraryColor {
    static let ink = Color(red: 0.15, green: 0.22, blue: 0.24)
    static let paper = Color(red: 0.99, green: 0.98, blue: 0.95)
    static let card = Color(red: 1, green: 0.997, blue: 0.985)
    static let accent = Color(red: 0.18, green: 0.34, blue: 0.43)
    static let teal = Color(red: 0.80, green: 0.92, blue: 0.90)
    static let sky = Color(red: 0.81, green: 0.88, blue: 0.98)
    static let pink = Color(red: 0.98, green: 0.85, blue: 0.89)
    static let yellow = Color(red: 1, green: 0.94, blue: 0.76)
    static let mint = Color(red: 0.84, green: 0.94, blue: 0.84)
    static let rose = Color(red: 0.96, green: 0.80, blue: 0.83)
    static let dim = Color(red: 0.32, green: 0.37, blue: 0.38)
    static let depth = Color(red: 0.37, green: 0.48, blue: 0.48)
    static let line = ink.opacity(0.17)
    static let danger = Color(red: 0.57, green: 0.25, blue: 0.33)
}

enum LibraryType {
    static func register() {
        guard let url = Bundle.main.url(forResource: "BricolageGrotesque", withExtension: "ttf", subdirectory: "Fonts") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }

    static func display(_ size: CGFloat) -> Font { font(size, weight: 800, opticalSize: 72, width: 90) }

    static func reading(_ size: CGFloat) -> Font { font(size, weight: 500, opticalSize: 14, width: 100) }

    private static func font(_ size: CGFloat, weight: Int, opticalSize: Int, width: Int) -> Font {
        let traits = [
            0x77676874: weight,      // wght
            0x6F70737A: opticalSize, // opsz
            0x77647468: width,       // wdth
        ]
        let descriptor = CTFontDescriptorCreateWithAttributes([
            kCTFontFamilyNameAttribute: "Bricolage Grotesque",
            kCTFontVariationAttribute: traits,
        ] as CFDictionary)
        let font = CTFontCreateWithFontDescriptor(descriptor, size, nil)
        guard CTFontCopyFamilyName(font) as String == "Bricolage Grotesque" else {
            return .system(size: size, weight: weight >= 700 ? .black : .medium, design: .rounded)
        }
        return Font(font)
    }
}

struct PlayfulTitle: View {
    let title: String
    let size: CGFloat
    var color = LibraryColor.ink
    var printOffset: Color? = nil

    // Compose Latin display lettering one character at a time. Keep normal
    // shaping for other scripts and normal wrapping for longer customer names.
    private var canArrangeLetters: Bool {
        title.count <= 28 && title.unicodeScalars.allSatisfy {
            (32...126).contains($0.value) || (192...591).contains($0.value)
        }
    }

    private static let rotation: [Double] = [-8, 3, -3, 6, -4, 2, 6, -5]
    private static let height: [CGFloat] = [1.09, 0.94, 1.02, 0.97, 1.08, 0.96, 1.01, 1.04]
    private static let rise: [CGFloat] = [-0.038, 0.035, -0.028, 0.04, -0.04, 0.018, -0.018, 0.03]

    var body: some View {
        if canArrangeLetters {
            ViewThatFits(in: .horizontal) {
                lettering
                Text(title).font(LibraryType.display(size)).foregroundStyle(color)
                    .lineLimit(2)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
        } else {
            Text(title).font(LibraryType.display(size)).foregroundStyle(color).lineLimit(2)
        }
    }

    private var lettering: some View {
        HStack(alignment: .firstTextBaseline, spacing: size * -0.012) {
            ForEach(Array(title.enumerated()), id: \.offset) { index, character in
                if character == " " {
                    Color.clear.frame(width: size * 0.27, height: 1)
                } else {
                    let style = index % Self.rotation.count
                    Text(String(character))
                        .font(LibraryType.display(size * Self.height[style]))
                        .foregroundStyle(color)
                        .background {
                            if let printOffset {
                                Text(String(character))
                                    .font(LibraryType.display(size * Self.height[style]))
                                    .foregroundStyle(printOffset)
                                    .offset(x: size * 0.042, y: size * 0.048)
                            }
                        }
                        .rotationEffect(.degrees(Self.rotation[style]))
                        .offset(y: size * Self.rise[style])
                }
            }
        }
        .padding(.horizontal, size * 0.045)
        .padding(.vertical, size * 0.075)
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct HoverSurface: ButtonStyle {
    var tint: Color = LibraryColor.card
    var emphasized = false
    var hoverTint: Color = LibraryColor.teal

    func makeBody(configuration: Configuration) -> some View {
        Surface(configuration: configuration, tint: tint, emphasized: emphasized, hoverTint: hoverTint)
    }

    private struct Surface: View {
        let configuration: Configuration
        let tint: Color
        let emphasized: Bool
        let hoverTint: Color
        @Environment(\.isEnabled) private var enabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var hover = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: emphasized ? 9 : 8)
            let pressed = configuration.isPressed
            let travel: CGFloat = reduceMotion || !enabled ? 0 : pressed ? 2 : hover ? -2 : 0
            let depth: CGFloat = emphasized ? 3 : hover && enabled ? 2 : 0
            let highlighted = enabled && (hover || pressed)
            configuration.label
                .padding(.horizontal, 11).padding(.vertical, 8)
                .foregroundStyle(LibraryColor.ink)
                .background {
                    ZStack {
                        shape.fill(LibraryColor.depth)
                            .opacity(depth == 0 ? 0 : 1)
                            .offset(x: depth, y: depth - travel)
                        shape.fill(enabled ? (highlighted ? hoverTint : tint) : LibraryColor.paper)
                    }
                }
                .overlay { shape.strokeBorder(LibraryColor.ink.opacity(emphasized || hover ? 0.8 : 0.18), lineWidth: emphasized ? 1.7 : 1) }
                .offset(y: travel)
                .opacity(enabled ? 1 : 0.68)
                .contentShape(Rectangle())
                .animation(reduceMotion ? nil : .spring(response: 0.23, dampingFraction: 0.75), value: hover)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.09), value: pressed)
                .onHover { hover = $0 }
        }
    }
}

struct StickerLabel: View {
    let title: String
    var color = LibraryColor.accent

    var body: some View {
        Text(title)
            .font(LibraryType.display(14))
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    func stickerField(focused: Bool = false, horizontalPadding: CGFloat = 11) -> some View {
        self.font(LibraryType.reading(15))
            .foregroundStyle(LibraryColor.ink)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, 8)
            .background {
                RoundedRectangle(cornerRadius: 8).fill(LibraryColor.yellow)
                    .offset(x: 2, y: 3)
                RoundedRectangle(cornerRadius: 8).fill(LibraryColor.card)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(focused ? LibraryColor.accent : LibraryColor.ink, lineWidth: focused ? 2 : 1.4)
            }
    }
}

private struct SparkSticker: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        var path = Path()
        for index in 0..<16 {
            let angle = CGFloat(index) * .pi / 8 - .pi / 2
            let radius = index.isMultiple(of: 2) ? outer : outer * 0.63
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

private enum PhotoArtwork {
    static let icon: NSImage = {
        if let url = Bundle.main.url(forResource: "SuperFastPhoto", withExtension: "icns"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
    }()
}

struct PhotoAppIcon: View {
    let size: CGFloat

    var body: some View {
        Image(nsImage: PhotoArtwork.icon)
            .resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct PhotoAppIconSticker: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hover = false

    var body: some View {
        ZStack {
            SparkSticker().fill(LibraryColor.sky)
                .overlay { SparkSticker().stroke(LibraryColor.ink, lineWidth: 1.5) }
                .frame(width: 43, height: 43).rotationEffect(.degrees(12)).offset(x: 43, y: -32)
            SparkSticker().fill(LibraryColor.paper)
                .overlay { SparkSticker().stroke(LibraryColor.ink, lineWidth: 1.5) }
                .frame(width: 29, height: 29).offset(x: -47, y: 30)
            PhotoAppIcon(size: 104)
            .rotationEffect(.degrees(hover && !reduceMotion ? 16 : 0))
            .rotation3DEffect(.degrees(hover && !reduceMotion ? 14 : 0), axis: (x: 0.7, y: 1, z: 0))
            .offset(y: hover && !reduceMotion ? -5 : 0)
        }
        .frame(width: 132, height: 104)
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.57), value: hover)
        .accessibilityHidden(true)
    }
}

struct SheetTitle: View {
    let title: String
    let icon: String
    var accent = LibraryColor.pink

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .frame(width: 38, height: 38)
                .background(accent, in: RoundedRectangle(cornerRadius: 9))
                .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(LibraryColor.ink, lineWidth: 1.5) }
                .rotationEffect(.degrees(-6))
                .accessibilityHidden(true)
            PlayfulTitle(title: title, size: 25)
        }
        .foregroundStyle(LibraryColor.ink)
        .padding(.bottom, 4)
    }
}
