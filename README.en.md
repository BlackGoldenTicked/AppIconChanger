# Miso

[简体中文](README.md) · [English](README.en.md)

A native macOS SwiftUI utility for browsing installed applications and applying a chosen `.icns` file as an app's Finder icon — without modifying the app bundle itself.

## Features

- Scan and list apps from `/Applications` and `~/Applications`
- Apply a selected `.icns` as the Finder icon for any app, in one click
- Icon Library: save frequently used `.icns` files for quick reuse
- Restore an app's original icon with one click
- Animated before / after icon transition preview
- Built-in shortcut to browse icons on macosicons.com

## Requirements

- macOS 14+
- Swift 6.0 (only required when building from source)

## Run

```bash
swift run Miso
```

## Build a standalone app

```bash
chmod +x Scripts/build-app.sh
bash Scripts/build-app.sh          # debug (default)
bash Scripts/build-app.sh release  # release
open dist/Miso.app
```

## Release

GitHub Actions (`.github/workflows/release.yml`) triggers on `v*` tags or manual dispatch:

1. Builds the release app bundle
2. Zips it to `dist/Miso.zip`
3. Uploads the artifact and creates a GitHub Release

To cut a release: `git tag v1.x.x && git push --tags`

## Notes

- Icon replacement uses `NSWorkspace.setIcon`, which writes only Finder custom-icon metadata and does not modify the target app's `Contents/Resources/`.
- If macOS denies the write, move the app to a writable location or adjust permissions and retry.
- Use **Restore Original** to remove the custom Finder icon.
- The app does not opt into App Sandbox (since `NSWorkspace.setIcon` needs bundle write access).
