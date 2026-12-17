import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum Rating: String, CaseIterable {
    case bad = "slecht"
    case good = "goed"

    // Display language is separate from the existing on-disk folder names.
    public var title: String { self == .good ? "Good" : "Bad" }
}

public struct PhotoMove: Equatable {
    public let original: URL
    public let destination: URL
    public let rating: Rating
}

public struct FolderSummary: Identifiable, Equatable {
    public let url: URL
    public let remaining: Int
    public var id: String { url.path }
    public var name: String { url.lastPathComponent }
    public init(url: URL, remaining: Int) { self.url = url; self.remaining = remaining }
}

public enum PhotoError: LocalizedError {
    case outsideDownloads, invalidFolder, unsafePhoto, unsafeDestination(String), originalOccupied

    public var errorDescription: String? {
        switch self {
        case .outsideDownloads: return "Choose a folder inside your Downloads folder."
        case .invalidFolder: return "This folder is no longer available. Please choose it again."
        case .unsafePhoto: return "This photo is no longer available in the selected folder. Refresh the folder."
        case .unsafeDestination(let name): return "‘\(name)’ is not a regular subfolder. Rename this file or link and try again."
        case .originalOccupied: return "The original filename is already in use. Nothing has been overwritten. Free up that name before undoing this rating."
        }
    }
}

/// File locations are the durable ratings. No photo metadata is rewritten.
public final class PhotoLibrary {
    public let downloads: URL
    private let files: FileManager
    private static let imageTypes = Set(CGImageSourceCopyTypeIdentifiers() as! [String])
    private static let rawExtensions: Set<String> = ["dng", "orf", "nef", "nrw", "cr2", "cr3", "arw", "srf", "sr2", "raf", "rw2", "pef", "rwl", "srw"]

    public init(downloads: URL, files: FileManager = .default) {
        self.downloads = downloads.standardizedFileURL.resolvingSymlinksInPath()
        self.files = files
    }

    public func validate(_ folder: URL) throws -> URL {
        let canonical = folder.standardizedFileURL.resolvingSymlinksInPath()
        guard canonical.path == downloads.path || canonical.path.hasPrefix(downloads.path + "/") else {
            throw PhotoError.outsideDownloads
        }
        let info = try canonical.resourceValues(forKeys: [.isDirectoryKey])
        guard info.isDirectory == true else { throw PhotoError.invalidFolder }
        return canonical
    }

    public func folders() throws -> [FolderSummary] {
        let contents = try files.contentsOfDirectory(at: downloads,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles])
        return try contents.filter {
            let info = try $0.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            return info.isDirectory == true && info.isSymbolicLink != true
        }.map { $0.standardizedFileURL.resolvingSymlinksInPath() }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            .map { FolderSummary(url: $0, remaining: (try? photos(in: $0).count) ?? 0) }
    }

    public func photos(in folder: URL) throws -> [URL] {
        let folder = try validate(folder)
        return try files.contentsOfDirectory(at: folder,
            includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles])
            .filter { isPhoto($0) }
            .map { $0.standardizedFileURL.resolvingSymlinksInPath() }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    public func count(_ rating: Rating, in folder: URL) -> Int {
        let destination = folder.appendingPathComponent(rating.rawValue, isDirectory: true)
        guard let info = try? destination.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
              info.isDirectory == true, info.isSymbolicLink != true else { return 0 }
        return (try? photos(in: destination).count) ?? 0
    }

    public func move(_ photo: URL, to rating: Rating, in folder: URL) throws -> PhotoMove {
        let folder = try validate(folder)
        guard photo.standardizedFileURL.deletingLastPathComponent().resolvingSymlinksInPath() == folder, isPhoto(photo) else {
            throw PhotoError.unsafePhoto
        }
        let destinationFolder = folder.appendingPathComponent(rating.rawValue, isDirectory: true)
        if let info = try? destinationFolder.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) {
            guard info.isDirectory == true, info.isSymbolicLink != true else {
                throw PhotoError.unsafeDestination(rating.rawValue)
            }
        } else {
            try files.createDirectory(at: destinationFolder, withIntermediateDirectories: false)
        }
        var destination = destinationFolder.appendingPathComponent(photo.lastPathComponent)
        var suffix = 2
        while files.fileExists(atPath: destination.path) {
            let ext = photo.pathExtension
            let name = photo.deletingPathExtension().lastPathComponent + " (\(suffix))" + (ext.isEmpty ? "" : "." + ext)
            destination = destinationFolder.appendingPathComponent(name)
            suffix += 1
        }
        // moveItem refuses an occupied destination, including a concurrent collision.
        try files.moveItem(at: photo, to: destination)
        return PhotoMove(original: photo, destination: destination, rating: rating)
    }

    public func undo(_ move: PhotoMove) throws {
        let folder = try validate(move.original.deletingLastPathComponent())
        let destinationFolder = folder.appendingPathComponent(move.rating.rawValue, isDirectory: true)
        let info = try destinationFolder.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard info.isDirectory == true, info.isSymbolicLink != true,
              move.destination.deletingLastPathComponent() == destinationFolder,
              isPhoto(move.destination) else { throw PhotoError.unsafePhoto }
        guard !files.fileExists(atPath: move.original.path) else { throw PhotoError.originalOccupied }
        try files.moveItem(at: move.destination, to: move.original)
    }

    private func isPhoto(_ url: URL) -> Bool {
        guard let info = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
              info.isRegularFile == true, info.isSymbolicLink != true else { return false }
        let ext = url.pathExtension.lowercased()
        guard !ext.isEmpty else { return false }
        if Self.rawExtensions.contains(ext) { return true }
        guard let type = UTType(filenameExtension: ext), type.conforms(to: .image) else { return false }
        return Self.imageTypes.contains(type.identifier)
    }
}
