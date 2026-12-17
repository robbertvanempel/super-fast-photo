import AppKit
import PhotoCore
import SwiftUI

extension Notification.Name {
    static let photoSwipe = Notification.Name("SuperFastPhoto.swipe")
}

final class PhotoAppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct SuperFastPhotoApp: App {
    @NSApplicationDelegateAdaptor(PhotoAppDelegate.self) private var delegate
    @StateObject private var model = PhotoModel()

    init() {
        // App-only preference: native menus, panels and system errors use English too.
        UserDefaults.standard.set(["en"], forKey: "AppleLanguages")
        LibraryType.register()
    }

    var body: some Scene {
        Window("Super Fast Photo", id: "photos") {
            PhotoView(model: model)
                .environment(\.locale, Locale(identifier: "en"))
                .frame(minWidth: 920, minHeight: 640)
        }
        .defaultSize(width: 1220, height: 820)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Choose photo folder…") { model.chooseFolder() }
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(model.transitioning)
            }
            CommandGroup(replacing: .undoRedo) {
                Button("Undo rating") { model.undo() }
                    .keyboardShortcut("z", modifiers: .command)
                    .disabled(model.history.isEmpty || model.scanning || model.transitioning)
            }
            CommandGroup(after: .toolbar) {
                Button(model.isFullscreen ? "Exit fullscreen" : "View photo fullscreen") { model.toggleFullscreen() }
                    .keyboardShortcut("f", modifiers: [])
                    .disabled(model.folder == nil || model.fullscreenTransition)
            }
            CommandMenu("Rate") {
                Button("Bad") { NotificationCenter.default.post(name: .photoSwipe, object: Rating.bad) }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(!model.canRate)
                Button("Good") { NotificationCenter.default.post(name: .photoSwipe, object: Rating.good) }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                    .disabled(!model.canRate)
                Divider()
                Button("Skip photo") { model.skip() }
                    .keyboardShortcut(.downArrow, modifiers: [])
                    .disabled(model.current == nil || model.loading || model.scanning || model.transitioning)
                Button("Refresh folders") {
                    model.refreshFolders()
                    if let folder = model.folder { model.select(folder, keepHistory: true) }
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(model.transitioning)
                Button("Show folder in Finder") { model.reveal() }
                    .keyboardShortcut("r", modifiers: [.command, .shift])
                    .disabled(model.folder == nil)
            }
        }
    }
}
