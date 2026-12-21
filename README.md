# SYNCRO — Godot starter project

A starter project for an Android-first open-world farming sandbox.

## Included in this starter
- Godot 4 project structure
- Basic 3D ground and player controller
- Keyboard movement for desktop testing
- Roblox-style orbit camera: right-mouse drag / mobile one-finger drag
- Zoom: mouse wheel / mobile two-finger pinch
- Simple plant/harvest interaction
- Thai, English, and Japanese translation data
- Initial architecture for future account, multiplayer, and content-update systems

## Open
1. Install Godot 4.3 or newer.
2. Import `project.godot`.
3. Press Run.

## Current limitations
This is a playable foundation, not a finished Roblox-scale online game.
- Multiplayer server and world persistence are not connected yet.
- Android touch controls and Android export signing still need implementation.
- The in-game version checker reads the latest GitHub Release and displays its notes; APK installation is handed off to Android.
- Downloadable content can be updated without replacing the APK; native code, engine, or permission changes may still require an APK update.

## Planned next systems
1. Android touch UI and camera controls.
2. Player accounts and secure `BM.ui` game sessions.
3. Multiplayer world server and saved player worlds.
4. Creator tools for building and publishing worlds.
5. Signed manifest + versioned content packs for in-game updates.
6. Language packs downloadable from the update service.


## Game discovery home screen

The app now opens on a Roblox-inspired game discovery screen before entering the 3D world.

- Experience cards show a title, genre, status, and a details button.
- Selecting "อ่านรายละเอียด" opens an information panel with a description and play status.
- "SYNCRO Farm Life" is currently the only playable starter experience and opens the existing farming world.
- "SYNCRO Open World" and "Creator Island" are displayed as upcoming experiences; their Play buttons remain disabled until those modes are implemented.

This is a native Godot UI prototype. The cards currently use generated color panels rather than uploaded game artwork, and the experience list is currently defined in `scripts/home_menu.gd`.


## Original SYNCRO visual assets

The game discovery screen now uses original project-owned SVG artwork rather than generic emoji or Android system emoji:

- `assets/covers/farm_life.svg`
- `assets/covers/open_world.svg`
- `assets/covers/creator_island.svg`
- `assets/icons/syncro_mark.svg`
- `assets/icons/home.svg`, `discover.svg`, `library.svg`, `settings.svg`, and `play.svg`

These are custom vector assets created for SYNCRO, so they can be recolored and refined as the game's visual identity develops. They are not third-party stock images. The current game cards and details panel load their matching SVG cover directly.


## In-game update system

- The home screen checks the latest published GitHub Release when the game starts.
- The "ตรวจสอบอัปเดต" button allows a manual check.
- The update dialog displays the installed version, latest version, and release notes.
- If the Release contains an APK asset, the update action opens that APK download URL; otherwise it opens the Release page.
- Android remains responsible for confirming and installing APK updates. The game does not bypass Android's package installer or silently replace itself.
- Content-only patch delivery is not implemented yet. This release checker updates the app package, not downloaded game-world content.
- Publish releases with semantic version tags such as `v0.1.1` and attach the signed APK as a `.apk` release asset.


## Android build automation

GitHub Actions builds the Android APK on pushes to `main` and version tags (`v*`). Open the repository Actions tab to view the build and download the `SYNCRO-Android-APK` artifact. Version-tag builds attach the APK to the matching GitHub Release.
