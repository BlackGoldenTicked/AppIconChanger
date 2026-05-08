# AppIconChanger

A native macOS SwiftUI utility for browsing installed applications and applying a selected `.icns` file as an application's Finder icon.

## Run

```bash
swift run AppIconChanger
```

The app scans `/Applications` and `~/Applications`.

## Build a double-clickable app

```bash
chmod +x Scripts/build-app.sh
Scripts/build-app.sh
open dist/AppIconChanger.app
```

## Notes

- Icon replacement uses `NSWorkspace.setIcon`, which applies a custom Finder icon without editing the target app bundle.
- If macOS denies the write, move the app to a writable location or adjust permissions before retrying.
- Use **Restore Original** to remove the custom Finder icon.
