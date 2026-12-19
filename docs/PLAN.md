# Mud County build plan

[Game design](../README.md) · [Milestones](https://github.com/Kodade/mud-county/milestones) · [Contributor guide](../AGENTS.md)

## First decision to test

Take the 65 m Mud Cut through soft ruts or follow the 79.2 m Sand Loop through a 0.24 m ford. Both join at the flags. Compare traction, steering and fuel left at the same recovery point.

[M1](https://github.com/Kodade/mud-county/pull/7) established the single trail. [M2](https://github.com/Kodade/mud-county/pull/8) added extraction and delivery. [M3](https://github.com/Kodade/mud-county/pull/9) added route guidance, truck setup and local checkpoints. [M4](https://github.com/Kodade/mud-county/pull/10) added Weekend events and local bests. [v0.1.0](../CHANGELOG.md) covers M0–M4. See the [handoff](HANDOFF.md#evidence-and-open-checks) for outstanding checks.

## Optional source preview

[Granite Creek](../README.md#granite-creek-source-preview) tests whether drivers can judge the crossing and changes in grip from the cab by sight and sound. It runs as a separate untimed drive with no recovery job, checkpoints or event records. Keep the Florida routes and Weekend rules unchanged. See the [playtest](HANDOFF.md#granite-creek-preview-playtest).

## Delivery order

| ID | Deliverable | Depends on | Done when |
| --- | --- | --- | --- |
| M0 | Scaffold and acceptance checks | — | Launch the project and run scripts/accept.sh from a clean checkout. |
| M1 | One truck and one trail | M0 | Drive a short sand-to-mud trail, see suspension travel and regain traction with low range. Stop, reverse and reset at a safe point. |
| M2 | First recovery | M1 | Anchor a winch and extract a stuck pickup. Detach under load, recover from a failed attempt and finish the delivery exactly once. |
| M3 | County routes | M2 | Offer alternate routes, shallow water, tires, lockers, damage and fuel. Verify a changed setup affects the route and a saved job resumes locally. |
| M4 | Weekend events | M3 | Complete an equipment delivery, a hill climb and a mud bog. Verify controller input, camera clearance, local records and a native desktop smoke run. |

Use one issue and PR per gameplay milestone. Parallelize independent work inside a milestone after agreeing on shared data and ownership. Update the checklist and README as features become playable.

## Implementation

Godot 4.8 · GDScript · Desktop first

`project.godot` boots `scenes/main.tscn`. Keep scene composition in `scenes/`, vehicle math and rules in `scripts/` and headless tests in `tests/`. Use the physics tick for forces.

Use a rigid chassis with raycast suspension at four wheels. Separate suspension travel, surface grip and drivetrain forces. Use the course geometry for both the north-up map and driving guidance. Route choice must leave both trails open. Bound winch forces, release on reset and keep mission progress independent of the camera.

Save versioned records locally. Verify empty, corrupt and older saves without overwriting recoverable data. Pause safely on lost focus. Use original assets and maintain [credits](../CREDITS.md).

## Acceptance

Run `scripts/accept.sh` in CI and locally. M0 checks project integrity. M1 adds an isolated slope comparison and a scripted drive through the scene. [Hands-on validation](HANDOFF.md) is pending.

**M1 regression cases** — Repeat the same slope in sand and mud, compare progress in two drive modes and reset while stuck. Check for unstable forces, floating wheels and a stranded camera.

**M2 regression cases** — Pull from a fixed anchor, pay out, pause, detach under load and retry. Verify reset clears both trucks’ cable forces. Require at least 1 m of pickup travel under tension toward the landing and an upright, grounded pickup in the marked zone. Count delivery once per attempt, even after re-entry. Check keyboard and controller feedback using the [playtest](HANDOFF.md#m2-recovery-playtest).

**M3 regression cases** — Follow both routes to the pickup. Compare stock and mud tires, axle locks on uneven grip, water drag, fuel under slip and power after impact. Check paused map controls separately from driving inputs. Resume a stopped job after relaunch and verify invalid saves leave the live job intact. See the [county routes playtest](HANDOFF.md#m3-county-routes-playtest).

**M4 regression cases** — Check idle staging, movement start, paused time, interrupted unloading, lane exits, airborne finishes, reversing and the 20 s bog boundary. Retry after success and failure. Confirm one result per run, faster times only, persistence after relaunch and preservation of invalid records. Verify event controls leave Recovery equipment and checkpoints intact.

Verify [desktop downloads](../README.md#download-and-play) separately on macOS, Windows and Linux. A later web edition at `mudcounty.kodade.com` depends on measured browser performance. Public deployment and DNS are separate decisions.
