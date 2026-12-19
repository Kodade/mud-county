![Mud County — an orange recovery truck crosses a flooded trail under mossy cypress trees](assets/brand/repo-header.png)

# Mud County

Explore rural Florida by truck and winch stranded vehicles out of the swamp.

**Single-player** · Godot 4.8 · GDScript · Desktop first · [MIT](LICENSE)

> **M2 · First recovery playtest**
> Run from source. Cross the flags at 65 m, then winch the stranded pickup back onto the marked sand. Route choices come in M3. There is no published build yet.

## Planned recovery loop

1. Choose a recovery job and scout a route through pine flatwoods, orange groves and cypress swamp.
2. Read the ruts and waterline. Switch from two-wheel drive to four-wheel drive or low range, lock the differentials and pick a line.
3. Find an anchor, take up the slack and pull the stranded vehicle onto firm ground. Bring it to the marked drop zone.
4. Use the same terrain for deliveries, exploration, timed hill climbs and weekend mud bogs. Tire choice, fuel and damage change which routes are practical.

## Feel and controls

See the [design guide](DESIGN.md) for terrain cues, the [recovery map and driver display](assets/brand/recovery-guide.png), landing page and [social card](assets/brand/mud-county-social.png).

Set the county in fictional rural Central Florida. Frame the truck against saw palmettos, sandy two-tracks, metal sheds and afternoon storms. Let mud depth show on the tires and make wheelspin audible before the truck bogs down.

| Action | Keyboard | Controller (Xbox labels) |
| --- | --- | --- |
| Forward / reverse | W / S | RT / LT |
| Steer | A / D | Left stick |
| Brake | Space | A |
| Cycle 2H → 4H → 4L | F | X |
| Attach / detach | E | B |
| Hold to reel in | Q | RB |
| Hold to pay out | Z | LB |
| Reset both trucks and restart in 2H | R | Y |
| Pause / resume | Esc | Start |

Losing focus pauses the drive. Resume explicitly after switching back.

## Run the trail

Install the standard Godot 4.8 stable editor and put `godot` on PATH. From the repository root run

```sh
godot --editor --path .
# Or run directly
godot --path .
scripts/accept.sh
```

`scripts/accept.sh` imports the project, runs headless regression tests and boots the main scene for a few frames. Test driving feel and packaging separately.

## Try the climb

Hold W straight down the ruts until the rear tires spin and speed falls to zero. Keep the throttle down. Tap F once to creep in 4H, then again for 4L. Brake at the checkered flags.

## Recover the pickup

Face the pickup and wait for **Hook pickup**. The brackets mark the nearest valid target ahead within 18 m. Press E, hold Space and reel in with Q for about 3½ seconds. Release both and reverse straight with S until **Pickup delivered** appears. The line releases automatically.

If you see **Overload**, hold Z to ease the load. To pull your own truck free at the first bog, hook the marked post instead, reel in and detach before driving on. See the [playtest](docs/HANDOFF.md) for failure and retry checks.

## Roadmap

- **M1** · One truck and one trail
- **M2** · First recovery
- **M3** · County routes
- **M4** · Weekend events

See the [build plan](docs/PLAN.md) for dependencies, the [issue tracker](https://github.com/Kodade/mud-county/issues) for active work and the [orchestrator handoff](docs/HANDOFF.md) to start development.

## Technical direction

Use a rigid chassis with raycast suspension at four wheels. Separate suspension travel, surface grip and drivetrain forces. Author a short route with tagged surface patches and fixed anchors. Bound winch forces, release on reset and keep mission progress independent of the camera.

Target macOS, Windows and Linux. A later web edition at `mudcounty.kodade.com` depends on measured browser performance. Keep saves and records on the player's device. No sign-in, multiplayer, telemetry or game server. Bundle runtime resources locally.

## Contributing and license

Read [AGENTS.md](AGENTS.md) for the project layout and checks. Include a repeatable test and describe the playtest in each gameplay PR.

Original project code and assets use the [MIT license](LICENSE). Use original designs, sounds and names. Document imported material, sources and redistribution terms in [credits](CREDITS.md).
