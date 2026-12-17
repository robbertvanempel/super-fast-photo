import Foundation
import PhotoCore

let files = FileManager.default
let root = files.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("SuperFastPhoto-checks-\(UUID().uuidString)")
try files.createDirectory(at: root, withIntermediateDirectories: true)
defer { try? files.removeItem(at: root) }
let library = PhotoLibrary(downloads: root)
let requestedAlbum = root.appendingPathComponent("Vakantie")
try files.createDirectory(at: requestedAlbum, withIntermediateDirectories: true)
let album = try library.validate(requestedAlbum)
var checks = 0
func check(_ condition: @autoclosure () throws -> Bool, _ label: String) throws {
    guard try condition() else { fatalError("MISLUKT: \(label)") }
    checks += 1
}
func rejects(_ label: String, _ action: () throws -> Void) throws {
    var rejected = false
    do { try action() } catch { rejected = true }
    try check(rejected, label)
}
let bytes = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=")!
let photo = album.appendingPathComponent("foto 1.png")
try bytes.write(to: photo)
try Data("tekst".utf8).write(to: album.appendingPathComponent("notitie.txt"))
try files.createDirectory(at: album.appendingPathComponent("Submap"), withIntermediateDirectories: true)
try bytes.write(to: album.appendingPathComponent("Submap/verborgen.png"))
let initialPhotos = try library.photos(in: album)
try check(initialPhotos == [photo], "alleen directe fotobestanden")
try check(library.folders().first?.remaining == 1, "Downloads-map met fototelling")
let accepted = try library.move(photo, to: .good, in: album)
try check(!files.fileExists(atPath: photo.path), "foto verplaatst, geen kopie")
try check(accepted.destination == album.appendingPathComponent("goed/foto 1.png"), "correcte goede submap")
try check(Data(contentsOf: accepted.destination) == bytes, "fotobytes intact")
try check(library.photos(in: album).isEmpty, "beoordeelde submappen uitgesloten")
try check(library.count(.good, in: album) == 1, "aantal goed")
try library.undo(accepted)
try check(Data(contentsOf: photo) == bytes, "ongedaan maken herstelt foto")
try check(!files.fileExists(atPath: accepted.destination.path), "ongedaan maken verplaatst terug")
let rejected = try library.move(photo, to: .bad, in: album)
try check(rejected.destination == album.appendingPathComponent("slecht/foto 1.png"), "correcte slechte submap")
try check(library.count(.bad, in: album) == 1, "aantal slecht")
try bytes.write(to: photo)
let duplicate = try library.move(photo, to: .bad, in: album)
try check(duplicate.destination.lastPathComponent == "foto 1 (2).png", "dubbele naam krijgt veilige suffix")
try check(Data(contentsOf: rejected.destination) == bytes, "bestaand bestand ongewijzigd")
try library.undo(duplicate)
try rejects("ongedaan maken overschrijft geen bestaande foto") { try library.undo(rejected) }
try check(files.fileExists(atPath: rejected.destination.path), "mislukte undo laat beoordeelde foto intact")
try files.removeItem(at: photo)
try library.undo(rejected)
let outside = files.temporaryDirectory.appendingPathComponent("outside-\(UUID().uuidString)")
try files.createDirectory(at: outside, withIntermediateDirectories: true)
defer { try? files.removeItem(at: outside) }
try rejects("mappen buiten Downloads geweigerd") { _ = try library.photos(in: outside) }
try rejects("foto uit andere map geweigerd") { _ = try library.move(photo, to: .good, in: root) }
let unsafe = root.appendingPathComponent("Onveilige map")
try files.createDirectory(at: unsafe, withIntermediateDirectories: true)
let unsafePhoto = unsafe.appendingPathComponent("foto.png")
try bytes.write(to: unsafePhoto)
try files.createSymbolicLink(at: unsafe.appendingPathComponent("goed"), withDestinationURL: outside)
try rejects("symlink-doelmap geweigerd") { _ = try library.move(unsafePhoto, to: .good, in: unsafe) }
try check(files.fileExists(atPath: unsafePhoto.path), "foto behouden na onveilig doel")
try Data("geen map".utf8).write(to: unsafe.appendingPathComponent("slecht"))
try rejects("bestand als doelmap geweigerd") { _ = try library.move(unsafePhoto, to: .bad, in: unsafe) }
try files.createSymbolicLink(at: album.appendingPathComponent("koppeling.png"), withDestinationURL: unsafePhoto)
try check(library.photos(in: album) == [photo], "symlink-foto uitgesloten")
try rejects("ontbrekende foto geweigerd") { _ = try library.move(album.appendingPathComponent("weg.png"), to: .good, in: album) }
print("\(checks) controles geslaagd: verplaatsen, herstel, naamconflicten, mapgrenzen en koppelingen.")
