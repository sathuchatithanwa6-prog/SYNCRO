# SYNCRO Live-Studio

SYNCRO Live-Studio is a standalone 3D world and model-building editor for SYNCRO projects.

## Target platforms
- PC (Windows desktop export) and Android are the initial targets.
- iOS is planned for a later release.

## Editor features in this build
- 3D viewport with orbit camera controls.
- Mouse wheel and touch pinch zoom; drag to orbit on desktop and Android.
- Create primitive parts: block, sphere, cylinder, capsule, plane, cone and torus, plus tree/building/spawn starter shapes.
- Object hierarchy selection, rename, duplicate and delete.
- Transform controls for position, rotation and scale.
- Basic material color presets.
- Save and reopen maps as `.syncromap` files.
- Save a selected part as a reusable `.syncromodel` and insert saved models into maps.

## Build
The GitHub Actions workflow exports an Android debug APK and a Windows desktop executable. Run it from the repository Actions tab or push a change under `live-studio/`. Download the `SYNCRO-Live-Studio-builds` artifact after a successful run.

## Current limitations
This is an early editor foundation, not feature parity with Roblox Studio. It currently has primitive-based modeling and simple transforms; it does not yet provide viewport click-picking, drag gizmos, multi-part model grouping, mesh sculpting, imported 3D assets, undo/redo, terrain tools, collaboration, cloud publishing, or a map play-test mode. The Godot project and exports must still pass CI and be tested on actual PC and Android devices before release.

## Project layout
- `project.godot` — Godot project configuration.
- `scenes/studio.tscn` — editor entry scene.
- `scripts/studio.gd` — editor UI, viewport, map and model workflows.
- `export_presets.cfg` — Android and Windows export presets.