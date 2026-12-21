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
- The in-game content patcher is not connected to a live update server yet.
- Downloadable content can be updated without replacing the APK; native code, engine, or permission changes may still require an APK update.

## Planned next systems
1. Android touch UI and camera controls.
2. Player accounts and secure `BM.ui` game sessions.
3. Multiplayer world server and saved player worlds.
4. Creator tools for building and publishing worlds.
5. Signed manifest + versioned content packs for in-game updates.
6. Language packs downloadable from the update service.
