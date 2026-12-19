![Mud County — an orange recovery truck crosses a flooded trail under mossy cypress trees](assets/brand/repo-header.png)

# Mud County

Explore rural Florida by truck and winch stranded vehicles out of the swamp.

**Single-player** · Godot 4.8 · GDScript · Desktop first · [MIT](LICENSE)

## Download and play

Choose your platform under **Assets** on the [v0.1.0 GitHub release](https://github.com/Kodade/mud-county/releases/tag/v0.1.0). Download `SHA256SUMS.txt` and compare your archive’s SHA-256 hash with the entry for its filename before unpacking.

- **macOS universal** — Double-click the `.zip`, drag `Mud County.app` to Applications and open it.
- **Windows x64** — Choose **Extract All** on the `.zip`. Keep the data files beside `Mud County.exe` and run it from the extracted folder.
- **Linux x86_64** — Extract the `.tar.gz`, open a terminal in the folder containing the game and run `./Mud\ County.x86_64`.

You start in untimed Recovery. Press V at Start for [three timed events](#weekend-events) and local bests.

## Granite Creek source preview

The v0.1.0 downloads contain the Florida game. To try Granite Creek, [run from source](#run-from-source) and press **G** or **D-pad Down** at the start of a fresh Recovery, before touching the throttle or loading a job. You can also launch the drive directly from the repository root.

```sh
godot --path . res://scenes/granite.tscn
```

You start in the wagon’s cab in **4L**. Hold W or RT to drive straight through the creek and mud, then climb the granite to the overlook. Use the [usual steering, brake, range and locker controls](#driving).

| Action | Keyboard | Controller |
| --- | --- | --- |
| Switch between cab and chase | C | RB |
| Pause for controls or resume | Esc | Start |
| Retry in the cab in 4L | R | Y |
| Return to fresh Recovery while paused or at the overlook | G | D-pad Down |

The drive ends at the overlook. Retry or return to Florida. Your saved job and Weekend bests stay intact.

## Choose a line

You start behind the wheel. Press M to pause and open the north-up map. Use A or D to highlight a route, then M to drive. The selection changes the steering hints. You can take either trail at any time.

- **Mud Cut · 214 ft** — Drive straight up the ruts. The flags are 65 m north of Start. The map measures the slightly longer path over rolling ground. Try the [stock 2H climb](#try-the-climb) first. For more grip, fit mud tires at Start or shift into low range.
- **Sand Loop · 260 ft (79.2 m)** — Keep the stock tires and 2H. Ease left from Start, straighten through the ford and follow the bend back right. Watch the depth rise to about 9.4 in (0.24 m). Water slows the truck, and mud tires add rolling resistance on sand.

Brake at the flags facing the pickup. Crossing the flags finishes the trail. [Winch the pickup back onto the marked sand](#recover-the-pickup) to finish the job.

## Feel and controls

See the [design guide](DESIGN.md) for terrain cues, the [recovery map and driver display](assets/brand/recovery-guide.png), landing page and [social card](assets/brand/mud-county-social.png).

### Driving

| Action | Keyboard | Controller (Xbox labels) |
| --- | --- | --- |
| Forward / reverse | W / S | RT / LT |
| Steer | A / D | Left stick |
| Brake | Space | A |
| Cycle 2H → 4H → 4L | F | X |
| Toggle rear locker | L | D-pad left |
| Toggle front locker in 4H or 4L | H | D-pad right |
| Open Weekend events | V | D-pad up |
| Open county map in Recovery / event board during a run | M | View (Back) |
| Attach / detach | E | B |
| Hold to reel in | Q | RB |
| Hold to pay out | Z | LB |
| Reset Recovery or retry the event in 2H | R | Y |
| Pause / resume | Esc | Start |

Losing focus pauses the drive. Resume explicitly after switching back.

### While the map is open

| Action | Keyboard | Controller (Xbox labels) |
| --- | --- | --- |
| Select route guidance | A / D | D-pad left / right |
| Change tires while stopped at Start | T | Y |
| Save job | K | X |
| Resume saved job | J | B |
| Close map | M / Esc | View / Start |

### While the Weekend board is open

| Action | Keyboard | Controller (Xbox labels) |
| --- | --- | --- |
| Select activity | A / D | D-pad left / right |
| Change tires for the next run | T | Y |
| Start selection | Enter | A |
| Close and resume | V / Esc | D-pad up / Start |

## Weekend events

Stop upright at Start in a fresh Recovery with the cable off. Press V, choose an event and press Enter. If locked, close the board and reset with R first. Save any unfinished job before resetting.

Tap F twice for 4L before moving. Throttle or movement starts the clock. Opening the board pauses it. Timed runs have no map, winch or checkpoints. Stay upright with at least three wheels on the ground to unload or finish. On the hill and in the bog, you get only one chance to cross the finish each run.

- **Equipment delivery** — Take either trail. Brake inside the white landing by **UNLOAD**, just before the flags. Hold still for one full second until the pump leaves the bed. If you overshoot, back in and stop again.
- **Hill climb** — Drive straight up Mud Cut to the flags. Leaving the marked lane ends the run, even if you steer back in.
- **Mud bog** — Start in the ruts and cross the 72 ft (22 m) lane within 20 seconds. Leaving the lane, selecting reverse or rolling back past the start ends the run.

Press R to retry from staging. To switch events or return to Start with your Recovery setup, open the board and confirm your selection. Choosing Recovery while already on the job keeps your progress.

The board shows the fastest finish for each event across tire choices. Only a faster finish replaces a best in `user://weekend.json`. An unreadable or unsupported record file stays in place and blocks new records. The game reports the error and leaves your Recovery checkpoint alone.

## Traction and repairs

Lock an axle when one wheel spins and the other still has grip. Unlock before tight turns, especially at the front. Returning to 2H disengages the front locker.

Wheelspin burns extra fuel. An empty tank cuts drive power. Hard impacts increase damage and reduce power. Watch both percentages on the driver display. In Recovery, reset restarts the job in 2H with both axles unlocked, full fuel and no damage. Your tires stay fitted.

## Save and resume

Detach the cable and let both trucks settle upright on the trail. Open the map and press K before delivery. Each successful save replaces the single local checkpoint in `user://job.json`. Press J on the map after a reset or relaunch to restore both trucks, route guidance, equipment, fuel, damage, flag status and winch progress.

If loading fails, the current attempt stays intact. Before replacing an empty, corrupt or unsupported save, the game keeps a `job.json.bak.*` copy beside it. If backup fails, the save stops. To recover a compatible copy, close the game, preserve the current file and copy the backup to `job.json`.

## Run from source

Install the standard Godot 4.8 stable editor and put `godot` on PATH. From the repository root run

```sh
godot --editor --path .
# Or run directly
godot --path .
scripts/accept.sh
```

`scripts/accept.sh` imports the project, runs headless regression tests and boots the main scene for a few frames. Test driving feel and packaging separately.

## Try the climb

With stock tires, both lockers off and 2H selected, hold W straight down the ruts until the rear tires spin and speed falls to zero. Keep the throttle down. Tap F once to creep in 4H, then again for 4L. Brake at the checkered flags.

## Recover the pickup

Face the pickup and wait for **Hook pickup**. The brackets mark the nearest valid target ahead within 18 m. Press E, hold Space and reel in with Q for about 3½ seconds. Release both and reverse straight with S until **Pickup delivered** appears. The line releases automatically.

If you see **Overload**, hold Z to ease the load. To pull your own truck free at the first bog, hook the marked post instead, reel in and detach before driving on. See the [playtest](docs/HANDOFF.md) for failure and retry checks.

## Development

See the [v0.1.0 changelog](CHANGELOG.md) for M0–M4, the [build plan](docs/PLAN.md) for dependencies and the [handoff](docs/HANDOFF.md) for playtests and open checks. Track active work in [GitHub issues](https://github.com/Kodade/mud-county/issues).

## Technical direction

Use a rigid chassis with raycast suspension at four wheels. Separate suspension travel, surface grip and drivetrain forces. Build the map and guidance from the same route points as the course. Bound winch forces, release on reset and keep mission progress independent of the camera.

Target macOS, Windows and Linux. Keep saves and records on the player's device. No sign-in, multiplayer, telemetry or game server. Bundle runtime resources locally.

## Contributing and license

Read [AGENTS.md](AGENTS.md) for the project layout and checks. Include a repeatable test and describe the playtest in each gameplay PR.

Original project code and assets use the [MIT license](LICENSE). Use original designs, sounds and names. Document imported material, sources and redistribution terms in [credits](CREDITS.md).
