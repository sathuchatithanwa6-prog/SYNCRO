# SYNCRO Live-Studio

SYNCRO Live-Studio is a separate Android-first **3D map creation app** for building worlds intended for SYNCRO games.

## Implemented starter map-editor features
- 3D map viewport with orbit camera controls (drag to rotate, zoom buttons and mouse wheel).
- Add basic map objects: ground, trees, buildings, blocks, and player spawn markers.
- Name and save maps as `.syncromap` JSON files in the app's private storage.
- List and reopen saved maps.
- Separate Android app project and debug APK export workflow.

## Not implemented yet
This is an early map-editor foundation. It does not yet include terrain sculpting/painting, object selection and moving, rotation/scale gizmos, asset importing, undo/redo, multiplayer collaboration, cloud publishing, or an in-app map test/play mode. Those are planned editor capabilities, not currently working features.

## Android APK build
The GitHub Actions workflow **Build SYNCRO Live-Studio APK** exports a debug APK using Godot 4.4.1. Run it from the repository's **Actions** tab with **Run workflow**, then download the artifact named `SYNCRO-Live-Studio-debug-apk` after a successful run.

The Android export environment has not yet been validated by a successful workflow run, so an installable APK is not confirmed yet.
