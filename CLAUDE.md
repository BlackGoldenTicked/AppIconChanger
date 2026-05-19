# Miso — CLAUDE.md

## Project Overview

A native macOS SwiftUI utility that lets users browse installed applications and apply a custom `.icns` file as the app's Finder icon via `NSWorkspace.setIcon`.

- **Language**: Swift 6.0 (strict concurrency)
- **Platform**: macOS 14+
- **No external dependencies** — pure Swift Package Manager

## Architecture

```
Sources/Miso/
├── MisoApp.swift     # @main entry, injects environment objects
├── ApplicationStore.swift      # @MainActor ObservableObject — app list + icon ops
├── ApplicationInfo.swift       # Value type — immutable app model
├── ContentView.swift           # NavigationSplitView, sidebar + detail
├── IconLibrary.swift           # IconLibraryStore + IconEntry model
├── IconLibraryView.swift       # Grid view — browse saved icons
├── IconLibraryManageView.swift # Add/remove icons from library
└── IconTransitionView.swift    # Animated before/after icon preview
```

**Pattern**: MVVM with `@EnvironmentObject` stores. Views are read-only; all mutations go through stores.

## Build & Run

```bash
# Run in development
swift run Miso

# Build distributable .app bundle
bash Scripts/build-app.sh           # debug (default)
bash Scripts/build-app.sh release   # release

# Output: dist/Miso.app
open dist/Miso.app
```

## Release

GitHub Actions (`.github/workflows/release.yml`) triggers on `v*` tags or `workflow_dispatch`:
1. Builds release app bundle via `Scripts/build-app.sh release`
2. Zips to `dist/Miso.zip`
3. Uploads artifact + creates GitHub Release

To release: `git tag v1.x.x && git push --tags`

## Key Constraints

- **Swift 6 strict concurrency**: All UI code must be `@MainActor`. Background work uses `nonisolated` + `async`. Never use `Task.detached` without isolation annotation.
- **No Sandbox**: The app uses `NSWorkspace.setIcon` which requires write access to app bundles. No entitlements file — do not add App Sandbox.
- **App scan dirs**: `/Applications` and `~/Applications` only.
- **Icon apply mechanism**: `NSWorkspace.setIcon(_:forFile:options:)` — sets a Finder custom icon without modifying the app bundle's `Contents/Resources/`.

## Code Conventions

- Stores are `@MainActor final class` conforming to `ObservableObject`
- Models (`ApplicationInfo`, `IconEntry`) are immutable `struct`s — never mutate in place
- Views split into `private var` computed properties; keep `body` under 20 lines
- File size target: 200–400 lines; extract to new file when exceeding ~500 lines
- No third-party packages — keep zero-dependency policy

## Testing

Currently no test targets. When adding tests:
```bash
swift test
```

Add a `Tests/MisoTests/` target in `Package.swift` for unit tests on store logic. UI is not unit-testable (AppKit interaction); use manual smoke testing.

## Common Tasks

| Task | Command |
|------|---------|
| Build debug | `swift build` |
| Build release app | `bash Scripts/build-app.sh release` |
| Run | `swift run Miso` |
| Open built app | `open dist/Miso.app` |
| Check Swift version | `swift --version` |
