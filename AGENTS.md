# Mud County

Explore rural Florida by truck and winch stranded vehicles out of the swamp. M1–M3 landed in #7, #8 and #9. Start with [the M4 Weekend events playtest and open checks](docs/HANDOFF.md) and verify the [milestone plan](docs/PLAN.md) against current issues and source.

## Local workflow

Install the standard Godot 4.8 stable editor and put `godot` on PATH.

```sh
godot --editor --path .
# Or run directly
godot --path .
scripts/accept.sh
```

`scripts/accept.sh` imports the project, runs the headless regression suite and boots the main scene for a few frames. Test driving feel and packaging separately.

## Architecture

Follow [DESIGN.md](DESIGN.md) for the approved truck, terrain, camera and driver display. Godot imports the textures in `assets/icons/` and skips the promotional files in `assets/brand/`.

`project.godot` boots `scenes/main.tscn`. Keep scene composition in `scenes/`, vehicle math and rules in `scripts/` and headless tests in `tests/`. Use the physics tick for forces.

Use a rigid chassis with raycast suspension at four wheels. Separate suspension travel, surface grip and drivetrain forces. Use course route points for the map and guidance. Keep the choice advisory and the map paused. Bound winch forces, release on reset and keep mission progress independent of the camera.

## Review

- Repeat the same slope in sand and mud, compare progress in two drive modes and reset while stuck. Check for unstable forces, floating wheels and a stranded camera.
- Test the fixed anchor, detach under load, retry and verify one delivery per attempt. Keep the trail flag separate from delivery.
- Drive both routes to the same recovery. Compare tires and lockers, check depth through the ford and resume a stopped job after relaunch. Preserve unreadable saves before replacement.
- Keep Recovery untimed. Check all three events, pause, failure, retry and return to Recovery. Use injected temporary paths for job and record tests. Keep unreadable records intact.
- Extend `scripts/accept.sh` as behavior lands. Keep checks reproducible on a clean clone.
- Record actual devices, resolution, performance and playtest observations separately from automated results.
- Preserve single-player offline operation, local saves and MIT distribution. Keep runtime assets local and record their provenance.
- Work in this repository alone. Keep credentials, signing, hosting and releases out of gameplay changes.
