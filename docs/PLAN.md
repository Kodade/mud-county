# Mud County build plan

[Game design](../README.md) · [Milestones](https://github.com/Kodade/mud-county/milestones) · [Contributor guide](../AGENTS.md)

## First decision to test

An old pickup is sunk to its axles beyond a flooded trail. The short route crosses soft mud. The long route has firmer sand and a better angle for the winch. You have to get both trucks out.

[M1](https://github.com/Kodade/mud-county/pull/7) established the single trail. [M2](https://github.com/Kodade/mud-county/issues/2) tests extraction and delivery on that trail. The route choice above belongs to [M3](https://github.com/Kodade/mud-county/issues/3).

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

Use a rigid chassis with raycast suspension at four wheels. Separate suspension travel, surface grip and drivetrain forces. Author a short route with tagged surface patches and fixed anchors. Bound winch forces, release on reset and keep mission progress independent of the camera.

Save versioned records locally. Verify empty, corrupt and older saves without overwriting recoverable data. Pause safely on lost focus. Use original assets and maintain [credits](../CREDITS.md).

## Acceptance

Run `scripts/accept.sh` in CI and locally. M0 checks project integrity. M1 adds an isolated slope comparison and a scripted drive through the scene. [Hands-on validation](HANDOFF.md) is pending.

**M1 regression cases** — Repeat the same slope in sand and mud, compare progress in two drive modes and reset while stuck. Check for unstable forces, floating wheels and a stranded camera.

**M2 regression cases** — Pull from a fixed anchor, pay out, pause, detach under load and retry. Verify reset clears both trucks’ cable forces. Require at least 1 m of pickup travel under tension toward the landing and an upright, grounded pickup in the marked zone. Count delivery once per attempt, even after re-entry. Check keyboard and controller feedback using the [playtest](HANDOFF.md#m2-recovery-playtest).

Target macOS, Windows and Linux. A later web edition at `mudcounty.kodade.com` depends on measured browser performance. Release packaging, public deployment and DNS are separate decisions.
