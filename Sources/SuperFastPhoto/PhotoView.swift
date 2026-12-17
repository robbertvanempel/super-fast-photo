import AppKit
import PhotoCore
import SwiftUI

struct PhotoView: View {
    @ObservedObject var model: PhotoModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag: CGFloat = 0

    private var dragRating: Rating? { abs(drag) > 25 ? (drag > 0 ? .good : .bad) : nil }
    private var fullscreen: Bool { model.isFullscreen && model.folder != nil }

    var body: some View {
        Group {
            if fullscreen { fullscreenReview }
            else { workspace }
        }
        .background(PhotoWindowReader { window in
            model.window = window
            model.isFullscreen = window.styleMask.contains(.fullScreen)
        })
        .foregroundStyle(LibraryColor.ink)
        .font(LibraryType.reading(14))
        .preferredColorScheme(.light)
        .tint(LibraryColor.accent)
        .task { model.refreshFolders() }
        .onReceive(NotificationCenter.default.publisher(for: .photoSwipe)) { message in
            if let rating = message.object as? Rating { swipe(rating) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)) { event in
            guard let window = event.object as? NSWindow, window === model.window else { return }
            model.fullscreenTransition = true
            model.isFullscreen = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { event in
            guard let window = event.object as? NSWindow, window === model.window else { return }
            model.isFullscreen = true
            model.fullscreenTransition = false
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification)) { event in
            guard let window = event.object as? NSWindow, window === model.window else { return }
            model.fullscreenTransition = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)) { event in
            guard let window = event.object as? NSWindow, window === model.window else { return }
            model.isFullscreen = false
            model.fullscreenTransition = false
        }
        .onExitCommand { if model.isFullscreen { model.toggleFullscreen() } }
        .onChange(of: model.folder) { _, _ in drag = 0 }
        .alert("Could not complete action", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } })) {
            Button("OK", role: .cancel) { model.problem = nil }
        } message: { Text(model.problem ?? "") }
    }

    private var workspace: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(LibraryColor.line).frame(width: 2)
                .ignoresSafeArea(.container, edges: .vertical)
            VStack(spacing: 0) {
                hero
                if model.folder == nil { welcome }
                else { review }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(LibraryColor.paper)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 8) {
                PhotoAppIcon(size: 40)
                Text("Super Fast Photo")
                    .font(LibraryType.display(19))
                    .tracking(-0.3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.top, 19)
            Button { model.chooseFolder() } label: {
                Label("Choose photo folder", systemImage: "folder.badge.plus")
                    .font(LibraryType.display(14)).frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(HoverSurface(tint: LibraryColor.yellow, emphasized: true, hoverTint: LibraryColor.pink))
            HStack {
                Text("YOUR DOWNLOADS").font(LibraryType.display(11)).tracking(1.3)
                Spacer()
                Button { model.refreshFolders() } label: {
                    Image(systemName: "arrow.clockwise").font(.system(size: 12, weight: .bold))
                }.buttonStyle(.plain).help("Refresh the folders in Downloads (⌘R)")
                    .accessibilityLabel("Refresh folders")
            }.foregroundStyle(LibraryColor.accent)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    folderButton(model.library.downloads, name: "Loose photos", subtitle: "Directly in Downloads", count: nil)
                    ForEach(model.folders) { item in
                        folderButton(item.url, name: item.name, subtitle: nil, count: item.remaining)
                    }
                }
                // Leave room for the button's upward hover motion and spring overshoot.
                .padding(.top, 6).padding(.trailing, 5).padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).padding(.bottom, 20)
        .frame(width: 236).frame(maxHeight: .infinity)
        .background(LibraryColor.teal)
        .disabled(model.transitioning)
    }

    private func folderButton(_ url: URL, name: String, subtitle: String?, count: Int?) -> some View {
        let selected = model.folder == url
        return Button { model.select(url) } label: {
            HStack(spacing: 10) {
                Image(systemName: selected ? "folder.fill" : "folder")
                    .font(.system(size: 16, weight: .semibold)).frame(width: 19)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(LibraryType.display(13)).lineLimit(2).multilineTextAlignment(.leading)
                    if let subtitle { Text(subtitle).font(LibraryType.reading(10)).foregroundStyle(LibraryColor.dim) }
                }
                Spacer(minLength: 0)
                if let count {
                    Text("\(count)").font(LibraryType.display(11))
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(LibraryColor.paper, in: Capsule())
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(HoverSurface(tint: selected ? LibraryColor.yellow : LibraryColor.card.opacity(0.55),
                                  emphasized: selected, hoverTint: LibraryColor.yellow))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(url.path)
    }

    private var hero: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                PlayfulTitle(title: model.folder == nil ? "Look. Pick. Done." : "Your photo picks", size: 33, printOffset: LibraryColor.card)
                Text(model.folder?.lastPathComponent ?? "Make room for your best shots.")
                    .font(LibraryType.reading(13)).foregroundStyle(LibraryColor.dim).lineLimit(1)
            }
            Spacer(minLength: 0)
            PhotoAppIconSticker()
        }
        .padding(.horizontal, 28).padding(.top, 30).padding(.bottom, 21)
        .background(LibraryColor.pink)
        .overlay(alignment: .bottom) { Rectangle().fill(LibraryColor.line).frame(height: 2) }
    }

    private var welcome: some View {
        VStack(spacing: 25) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 24).fill(LibraryColor.teal).frame(width: 180, height: 147).rotationEffect(.degrees(-8)).offset(x: -9, y: 8)
                RoundedRectangle(cornerRadius: 24).fill(LibraryColor.card).frame(width: 180, height: 147)
                    .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(LibraryColor.ink, lineWidth: 2) }
                    .rotationEffect(.degrees(7))
                Image(systemName: "camera.fill").font(.system(size: 62, weight: .medium))
                    .foregroundStyle(LibraryColor.accent).rotationEffect(.degrees(7))
            }.padding(.bottom, 8).accessibilityHidden(true)
            VStack(spacing: 10) {
                PlayfulTitle(title: "What's a keeper?", size: 35)
                Text("Choose a folder from Downloads on the left.\nReview your photos one by one and swipe to sort.")
                    .font(LibraryType.reading(15)).foregroundStyle(LibraryColor.dim).lineSpacing(5).multilineTextAlignment(.center)
            }
            HStack(spacing: 14) {
                instruction("arrow.left", "Bad", "Move to slecht/", tint: LibraryColor.rose)
                instruction("arrow.right", "Good", "Move to goed/", tint: LibraryColor.mint)
            }.padding(.top, 5)
            Button { model.chooseFolder() } label: {
                Label("Choose your first photo folder", systemImage: "folder")
                    .font(LibraryType.display(15)).padding(.horizontal, 11).padding(.vertical, 4)
            }.buttonStyle(HoverSurface(tint: LibraryColor.yellow, emphasized: true, hoverTint: LibraryColor.teal))
            Text("Photos are moved into subfolders.")
                .font(LibraryType.reading(12)).foregroundStyle(LibraryColor.dim)
            Spacer()
        }.padding(30).frame(maxWidth: .infinity)
    }

    private func instruction(_ icon: String, _ title: String, _ detail: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 20, weight: .bold))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(LibraryType.display(16))
                Text(detail).font(LibraryType.reading(11)).foregroundStyle(LibraryColor.dim)
            }
        }.padding(16).frame(width: 185, alignment: .leading)
            .background(tint, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(LibraryColor.ink.opacity(0.6), lineWidth: 1.2) }
    }

    private var review: some View {
        VStack(spacing: 14) {
            HStack(spacing: 9) {
                Label(model.scanning ? "Reading folder…" : "\(model.pending.count) left", systemImage: "photo.stack")
                    .font(LibraryType.display(13))
                Spacer()
                counter(.bad, count: model.bad, tint: LibraryColor.rose)
                counter(.good, count: model.good, tint: LibraryColor.mint)
                Button { model.toggleFullscreen() } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(HoverSurface(tint: LibraryColor.yellow))
                .help("View and rate fullscreen (F or double-click the photo)")
                .accessibilityLabel("View photo fullscreen")
                .disabled(model.fullscreenTransition)
            }
            photoStage
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            footer
        }.padding(.horizontal, 25).padding(.top, 18).padding(.bottom, 18)
    }

    private func counter(_ rating: Rating, count: Int, tint: Color) -> some View {
        Button { model.reveal(rating) } label: {
            HStack(spacing: 6) {
                Image(systemName: rating == .good ? "checkmark" : "xmark").font(.system(size: 10, weight: .bold))
                Text("\(count) \(rating.title.lowercased())").font(LibraryType.display(12))
            }
        }.buttonStyle(HoverSurface(tint: tint, hoverTint: LibraryColor.yellow))
            .help("Open the \(rating.title.lowercased()) folder in Finder (\(rating.rawValue)/)")
    }

    private var photoStage: some View {
        ZStack {
            RoundedRectangle(cornerRadius: fullscreen ? 0 : 20)
                .fill(fullscreen ? Color.black : LibraryColor.ink.opacity(0.045))
            if model.scanning || model.loading {
                VStack(spacing: 13) {
                    ProgressView().controlSize(.regular).tint(fullscreen ? Color.white : LibraryColor.accent)
                    Text(model.scanning ? "Finding your photos…" : "Loading photo…")
                        .font(LibraryType.reading(13)).foregroundStyle(fullscreen ? Color.white.opacity(0.75) : LibraryColor.dim)
                }
            } else if let image = model.image {
                GeometryReader { geo in
                    let inset: CGFloat = fullscreen ? 0 : 16
                    ZStack {
                        if !fullscreen {
                            RoundedRectangle(cornerRadius: 12).fill(LibraryColor.depth.opacity(0.18)).offset(x: 4, y: 5)
                            RoundedRectangle(cornerRadius: 12).fill(LibraryColor.card)
                        }
                        Image(nsImage: image)
                            .resizable().aspectRatio(contentMode: .fit)
                            .padding(fullscreen ? 0 : 9)
                            .accessibilityLabel(model.current?.lastPathComponent ?? "Photo")
                    }
                    .frame(width: geo.size.width - inset * 2, height: geo.size.height - inset * 2)
                    .overlay {
                        if !fullscreen { RoundedRectangle(cornerRadius: 12).strokeBorder(LibraryColor.ink.opacity(0.6), lineWidth: 1.3) }
                    }
                    .overlay(alignment: drag > 0 ? .topLeading : .topTrailing) {
                        if let rating = dragRating {
                            Text(rating.title.uppercased()).font(LibraryType.display(30)).tracking(3)
                                .padding(.horizontal, 20).padding(.vertical, 10)
                                .background(rating == .good ? LibraryColor.mint : LibraryColor.rose, in: RoundedRectangle(cornerRadius: 9))
                                .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(LibraryColor.ink, lineWidth: 2) }
                                .rotationEffect(.degrees(rating == .good ? -12 : 12))
                                .padding(25).opacity(min(1, Double(abs(drag) / 90)))
                        }
                    }
                    .rotationEffect(.degrees(reduceMotion ? 0 : Double(drag / 45)))
                    .offset(x: inset + drag, y: inset)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { model.toggleFullscreen() }
                    .gesture(DragGesture(minimumDistance: 8)
                        .onChanged { value in
                            guard model.canRate else { return }
                            drag = value.translation.width
                        }
                        .onEnded { value in
                            guard model.canRate else { return }
                            let distance = value.translation.width
                            let predicted = value.predictedEndTranslation.width
                            if abs(distance) > 100 || (abs(distance) > 30 && abs(predicted) > 200) {
                                swipe(distance > 0 ? .good : .bad)
                            } else { withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { drag = 0 } }
                        })
                    .help(fullscreen ? "" : "Drag left for bad or right for good. Double-click for fullscreen.")
                }
            } else if model.previewFailed {
                VStack(spacing: 15) {
                    Image(systemName: "photo.badge.exclamationmark").font(.system(size: 40))
                    Text("This photo cannot be displayed").font(LibraryType.display(21))
                    Text("The file stays where it is. Skip this photo to continue.")
                        .font(LibraryType.reading(13)).foregroundStyle(LibraryColor.dim).multilineTextAlignment(.center)
                    Button("Skip this photo") { model.skip() }.buttonStyle(HoverSurface(tint: LibraryColor.yellow, emphasized: true))
                }.padding(25).foregroundStyle(fullscreen ? Color.white : LibraryColor.ink)
            } else {
                VStack(spacing: 17) {
                    Image(systemName: model.reviewed > 0 ? "checkmark.seal.fill" : "photo.on.rectangle.angled")
                        .font(.system(size: 54)).foregroundStyle(fullscreen ? LibraryColor.mint : LibraryColor.accent)
                    PlayfulTitle(title: model.reviewed > 0 ? "All sorted!" : "No photos to rate", size: 29,
                                 color: fullscreen ? .white : LibraryColor.ink)
                    Text(model.skipped > 0 ? "\(model.skipped) skipped photo(s) are still in the original folder." :
                            model.reviewed > 0 ? "Your photos are sorted into the goed and slecht subfolders." :
                            "This folder has no unsorted photos.\nChoose another folder, or add photos and press ⌘R.")
                        .font(LibraryType.reading(14)).foregroundStyle(fullscreen ? Color.white.opacity(0.75) : LibraryColor.dim).multilineTextAlignment(.center).lineSpacing(5)
                    if model.good + model.bad > 0 {
                        HStack(spacing: 12) {
                            Button("Open good photos") { model.reveal(.good) }.buttonStyle(HoverSurface(tint: LibraryColor.mint, emphasized: true))
                            Button("Open bad photos") { model.reveal(.bad) }.buttonStyle(HoverSurface(tint: LibraryColor.rose))
                        }
                    }
                }.padding(24).foregroundStyle(fullscreen ? Color.white : LibraryColor.ink)
            }
        }
    }

    private var fullscreenReview: some View {
        ZStack {
            Color.black
            photoStage.clipped()
            VStack {
                Spacer()
                HStack(spacing: 16) {
                    fullscreenArrow("arrow.left", label: "Bad", enabled: model.canRate) { swipe(.bad) }
                    fullscreenArrow("arrow.uturn.backward", label: "Undo",
                                    enabled: !model.history.isEmpty && !model.scanning && !model.transitioning) { model.undo() }
                    fullscreenArrow("arrow.down", label: "Skip photo",
                                    enabled: model.current != nil && !model.loading && !model.scanning && !model.transitioning) { model.skip() }
                    fullscreenArrow("arrow.right", label: "Good", enabled: model.canRate) { swipe(.good) }
                }
            }
            .padding(24).foregroundStyle(.white)
        }
        .ignoresSafeArea()
    }

    private func fullscreenArrow(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.85), radius: 3, y: 1)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var footer: some View {
        VStack(spacing: 11) {
            HStack(spacing: 8) {
                Text(model.current?.lastPathComponent ?? (model.scanning ? "Please wait…" : "All reviewed"))
                    .font(LibraryType.display(13)).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 5)
                if model.current != nil {
                    Button("Skip ↓") { model.skip() }.buttonStyle(.plain)
                        .font(LibraryType.reading(12)).foregroundStyle(LibraryColor.dim)
                        .disabled(model.loading || model.scanning || model.transitioning)
                }
            }
            HStack(spacing: 14) {
                Button { swipe(.bad) } label: {
                    Label("Bad", systemImage: "arrow.left").font(LibraryType.display(18))
                        .frame(maxWidth: .infinity).padding(.vertical, 7)
                }.buttonStyle(HoverSurface(tint: LibraryColor.rose, emphasized: true, hoverTint: LibraryColor.pink))
                    .disabled(!model.canRate).help("Left arrow · move to slecht/")
                Button { model.undo() } label: {
                    Image(systemName: "arrow.uturn.backward").font(.system(size: 18, weight: .bold)).padding(.vertical, 8)
                }.buttonStyle(HoverSurface(tint: LibraryColor.yellow, hoverTint: LibraryColor.teal))
                    .disabled(model.history.isEmpty || model.scanning || model.transitioning)
                    .help("Undo the last rating (⌘Z)").accessibilityLabel("Undo")
                Button { swipe(.good) } label: {
                    HStack { Text("Good"); Image(systemName: "arrow.right") }
                        .font(LibraryType.display(18)).frame(maxWidth: .infinity).padding(.vertical, 7)
                }.buttonStyle(HoverSurface(tint: LibraryColor.mint, emphasized: true, hoverTint: LibraryColor.teal))
                    .disabled(!model.canRate).help("Right arrow · move to goed/")
            }
            if let notice = model.notice {
                Text(notice).lineLimit(1).truncationMode(.middle)
                    .font(LibraryType.reading(11)).foregroundStyle(LibraryColor.dim)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func swipe(_ rating: Rating) {
        guard model.canRate else { return }
        model.transitioning = true
        withAnimation(reduceMotion ? nil : .easeIn(duration: 0.16)) { drag = rating == .good ? 1100 : -1100 }
        Task { @MainActor in
            if !reduceMotion { try? await Task.sleep(for: .milliseconds(165)) }
            model.transitioning = false
            var transaction = Transaction(); transaction.disablesAnimations = true
            withTransaction(transaction) {
                _ = model.rate(rating)
                drag = 0
            }
        }
    }
}

private struct PhotoWindowReader: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> WindowView {
        let view = WindowView()
        view.onWindow = onWindow
        return view
    }

    func updateNSView(_ view: WindowView, context: Context) { view.onWindow = onWindow }

    final class WindowView: NSView {
        var onWindow: ((NSWindow) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            DispatchQueue.main.async { [weak self, weak window] in
                if let window { self?.onWindow?(window) }
            }
        }
    }
}
