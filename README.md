![Mud County — an orange recovery truck crosses a flooded trail under mossy cypress trees](assets/brand/repo-header.png)

# Mud County

Explore rural Florida by truck and winch stranded vehicles out of the swamp.

**Single-player** · Godot 4.8 · GDScript · Desktop first · [MIT](LICENSE)

> **Development status — M1 playtest**
> Drive the 65 m trail from source. Recovery jobs, winching and route choices are planned. There is no published build yet.

An old pickup is sunk to its axles beyond a flooded trail. The short route crosses soft mud. The long route has firmer sand and a better angle for the winch. You have to get both trucks out.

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
| Reset to start in 2H | R | Y |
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

`scripts/accept.sh` imports the project, runs slope and integrated driving tests and boots the main scene for a few frames. Test driving feel and packaging separately.

## Try the climb

Hold W straight down the ruts until the rear tires spin and speed falls to zero. Keep the throttle down. Tap F once to creep in 4H, then again for 4L. Pass the checkered flags, brake and reverse. [Repeatable checks](docs/HANDOFF.md) cover reset and camera clearance.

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
