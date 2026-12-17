# Super Fast Photo

A free macOS app for sorting photos with a swipe. Drag right to keep a photo in `goed/` and left to move it to `slecht/`. After reviewing the rejects, you can move `slecht/` to the Trash in Finder.

## Download

[Download Super Fast Photo for Mac](https://github.com/robbertvanempel/super-fast-photo/releases/latest/download/Super-Fast-Photo-macOS.zip) for macOS 14 or later on Apple silicon and Intel. Unzip the download and drag **Super Fast Photo.app** into Applications.

This release uses an ad-hoc signature and lacks Apple notarization. macOS may show a verification prompt on first launch. [Apple explains the prompt and how to open a trusted app](https://support.apple.com/en-us/102445).

## Use the app

The app menus are in English. Rated photos go to `goed/` (good) and `slecht/` (bad).

Choose a folder in the sidebar, or use **Choose photo folder** (⌘O) to select a subfolder inside Downloads. Only photos directly inside that folder are reviewed; subfolders are not scanned. **Loose photos** shows photos directly in Downloads.

- **←**, **Bad**, or drag left: move the photo to `slecht/` inside the selected folder.
- **→**, **Good**, or drag right: move the photo to `goed/` inside the selected folder.
- **⌘Z** or the yellow undo button: undo the last rating in the current folder session. Repeat to undo earlier ratings.
- **↓** or **Skip**: leave the file in place and continue. ⌘R puts skipped photos back in the queue.
- **⌘R**: refresh Downloads and the selected folder. Click a counter to open its subfolder in Finder.
- **F**, double-click the photo, or click the fullscreen button: view and rate fullscreen against a black background. Arrow keys, mouse swipes, rating buttons and ⌘Z still work. Fullscreen shows only the photo and four plain monochrome arrows at the bottom: **←** (Bad), **↶** (Undo), **↓** (Skip), **→** (Good), without labels, button backgrounds or a surrounding panel. **Escape**, **F**, double-click, or **View → Exit fullscreen** returns to the window with the same photo and progress. The green macOS window button works too.

Output subfolders are created on the first rating. Photos are moved without changing their content or metadata. Existing files are never overwritten: a duplicate filename receives a suffix such as ` (2)`. Undo refuses to overwrite an occupied original filename. Ratings survive a restart through their file locations; undo history lasts for the current folder session. Choosing another folder starts a new session.

Previews use macOS ImageIO with orientation correction, a maximum of 3840 pixels, and a small cache for upcoming photos. Supported photo formats and RAW extensions are recognized. Files macOS cannot preview can be skipped. RAW and JPEG files are reviewed separately. No uploads, account or network service are used.

## Build

Requires macOS 14 or later, Swift 5.10 or later, and the Apple Command Line Tools.

```sh
swift run --package-path . --scratch-path "$HOME/Library/Caches/SuperFastPhotoBuild" PhotoChecks
bash Packaging/build-app.sh
```

The build creates an ad-hoc signed universal app at `~/Applications/Super Fast Photo.app`. Supply a new `.app` destination as an argument to build elsewhere. Existing apps are not overwritten. The camera icon is rendered in all Mac icon sizes from `Packaging/icon.swift`.
