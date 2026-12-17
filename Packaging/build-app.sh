#!/bin/bash
set -euo pipefail
source_dir="$(cd "$(dirname "$0")/.." && pwd)"
scratch="${PHOTO_BUILD_DIR:-$HOME/Library/Caches/SuperFastPhotoBuild}"
destination="${1:-$HOME/Applications/Super Fast Photo.app}"
if [[ -e "$destination" || "$destination" != *.app ]]; then
    printf 'Choose a new destination ending in .app: %s\n' "$destination" >&2
    exit 1
fi
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
app="$temp/Super Fast Photo.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
binaries=()
for arch in arm64 x86_64; do
    build_args=(--package-path "$source_dir" --scratch-path "$scratch/$arch" --arch "$arch" -c release)
    swift build "${build_args[@]}" --product SuperFastPhoto
    bin_dir="$(swift build "${build_args[@]}" --show-bin-path)"
    binaries+=("$bin_dir/SuperFastPhoto")
done
executable="$app/Contents/MacOS/SuperFastPhoto"
lipo -create "${binaries[@]}" -output "$executable"
strip -S "$executable"
chmod 755 "$executable"
swift "$source_dir/Packaging/icon.swift" "$temp/SuperFastPhoto.iconset"
iconutil -c icns -o "$app/Contents/Resources/SuperFastPhoto.icns" "$temp/SuperFastPhoto.iconset"
cp -R "$source_dir/Packaging/Fonts" "$app/Contents/Resources/Fonts"
cp "$source_dir/Packaging/Info.plist" "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
mkdir -p "$(dirname "$destination")"
ditto "$app" "$destination"
printf 'Super Fast Photo is installed at %s\n' "$destination"
