import AppKit
import ImageIO
import PhotoCore
import SwiftUI

private final class PreviewCache: @unchecked Sendable {
    static let shared = PreviewCache()
    private let images = NSCache<NSURL, CGImage>()

    private init() { images.totalCostLimit = 160 * 1024 * 1024; images.countLimit = 5 }

    func image(_ url: URL) -> CGImage? {
        if let image = images.object(forKey: url as NSURL) { return image }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 3840,
                kCGImageSourceShouldCacheImmediately: true,
              ] as CFDictionary) else { return nil }
        images.setObject(image, forKey: url as NSURL, cost: image.bytesPerRow * image.height)
        return image
    }

    func clear() { images.removeAllObjects() }
}

@MainActor
final class PhotoModel: ObservableObject {
    let library = PhotoLibrary(downloads: FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0])
    @Published var folders: [FolderSummary] = []
    @Published var folder: URL?
    @Published var pending: [URL] = []
    @Published var image: NSImage?
    @Published var loading = false
    @Published var scanning = false
    @Published var transitioning = false
    @Published var previewFailed = false
    @Published var good = 0
    @Published var bad = 0
    @Published var history: [PhotoMove] = []
    @Published var skipped = 0
    @Published var problem: String?
    @Published var notice: String?
    @Published var isFullscreen = false
    @Published var fullscreenTransition = false
    weak var window: NSWindow?
    private var previewTask: Task<Void, Never>?
    private var scanID = UUID()

    var current: URL? { pending.first }
    var canRate: Bool { current != nil && image != nil && !loading && !scanning && !transitioning && problem == nil }
    var reviewed: Int { history.count }
    func toggleFullscreen() {
        guard !fullscreenTransition, let window else { return }
        window.toggleFullScreen(nil)
    }

    func refreshFolders() {
        Task {
            do {
                let root = library.downloads
                let result = try await Task.detached(priority: .userInitiated) { try PhotoLibrary(downloads: root).folders() }.value
                folders = result
            } catch { problem = "Could not open Downloads. \(error.localizedDescription)" }
        }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose a photo folder in Downloads"
        panel.message = "Only photos directly inside the selected folder will be rated."
        panel.directoryURL = library.downloads
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose folder"
        if panel.runModal() == .OK, let url = panel.url { select(url) }
    }

    func select(_ url: URL, keepHistory: Bool = false) {
        guard !transitioning else { return }
        do {
            let canonical = try library.validate(url)
            let preserve = keepHistory && canonical == folder
            let id = UUID()
            scanID = id
            previewTask?.cancel()
            PreviewCache.shared.clear()
            folder = canonical
            pending = []
            image = nil
            scanning = true
            previewFailed = false
            if !preserve { history = [] }
            skipped = 0
            notice = nil
            let root = library.downloads
            Task {
                do {
                    let result = try await Task.detached(priority: .userInitiated) {
                        let store = PhotoLibrary(downloads: root)
                        return (try store.photos(in: canonical), store.count(.good, in: canonical), store.count(.bad, in: canonical))
                    }.value
                    guard scanID == id else { return }
                    pending = result.0; good = result.1; bad = result.2
                    scanning = false
                    loadPreview()
                } catch {
                    guard scanID == id else { return }
                    scanning = false
                    problem = error.localizedDescription
                }
            }
        } catch { problem = error.localizedDescription }
    }

    @discardableResult
    func rate(_ rating: Rating) -> Bool {
        guard canRate, let current, let folder else { return false }
        do {
            let move = try library.move(current, to: rating, in: folder)
            history.append(move)
            pending.removeFirst()
            if rating == .good { good += 1 } else { bad += 1 }
            notice = "\(current.lastPathComponent) → \(rating.title) (\(rating.rawValue)/)"
            updateFolderCount(delta: -1)
            loadPreview()
            return true
        } catch { problem = error.localizedDescription; return false }
    }

    func undo() {
        guard !scanning, !transitioning, let move = history.last else { return }
        do {
            try library.undo(move)
            history.removeLast()
            pending.insert(move.original, at: 0)
            if move.rating == .good { good -= 1 } else { bad -= 1 }
            notice = "Rating undone"
            updateFolderCount(delta: 1)
            loadPreview()
        } catch { problem = error.localizedDescription }
    }

    func skip() {
        guard current != nil, !scanning, !loading, !transitioning else { return }
        pending.removeFirst()
        skipped += 1
        notice = "Skipped; the photo stays in its original folder."
        loadPreview()
    }

    func reveal(_ rating: Rating? = nil) {
        guard let folder else { return }
        let target = rating.map { folder.appendingPathComponent($0.rawValue, isDirectory: true) } ?? folder
        if FileManager.default.fileExists(atPath: target.path) { NSWorkspace.shared.open(target) }
        else { NSWorkspace.shared.open(folder) }
    }

    private func updateFolderCount(delta: Int) {
        guard let folder, let i = folders.firstIndex(where: { $0.url == folder }) else { return }
        folders[i] = FolderSummary(url: folder, remaining: max(0, folders[i].remaining + delta))
    }

    private func loadPreview() {
        previewTask?.cancel()
        image = nil
        previewFailed = false
        guard let url = current else { loading = false; return }
        loading = true
        let next = Array(pending.dropFirst().prefix(2))
        previewTask = Task {
            let cgImage = await Task.detached(priority: .userInitiated) { PreviewCache.shared.image(url) }.value
            guard !Task.isCancelled, current == url else { return }
            image = cgImage.map { NSImage(cgImage: $0, size: .zero) }
            previewFailed = cgImage == nil
            loading = false
            Task.detached(priority: .utility) {
                for item in next { _ = PreviewCache.shared.image(item) }
            }
        }
    }
}
