# Mud County · orchestrator handoff

[Issue #1](https://github.com/Kodade/mud-county/issues/1) · [Controls](../README.md#feel-and-controls) · [Plan](PLAN.md) · [Design](../DESIGN.md)

## Resume development

Work only in Mud County. Read [AGENTS.md](../AGENTS.md), the README and the approved [design guide](../DESIGN.md) for the truck, terrain, chase camera and driver display. Verify the current branch and base against the source, [open issues](https://github.com/Kodade/mud-county/issues) and plan. Start with the first unfinished milestone, currently M1, **One truck and one trail** (#1). Winching and the map come later.

Run `scripts/accept.sh` with standard Godot 4.8 stable before editing and after integration. It imports the project, compares sand and mud on the same 10% slope, checks inverted cab clearance and reset, drives the main scene with input events and verifies startup.

Use separate worktrees for independent workers. Integrate the pickup, trail, then vehicle physics and game scene into one M1 PR. Review the full branch diff and include the test plan, playtest results and remaining gaps. Leave releases and deployments for explicit approval.

## M1 playtest

Run `godot --path .` at 1280 × 720 and 1920 × 1080. Check HUD legibility and camera clearance at both sizes.

1. Hold W without steering. Watch the tires move under the fenders. The truck should bog around 31 m, with rear wheelspin, rising engine pitch and orange slip segments. Release W and press R while stuck. Check for a stationary 2H restart with the camera behind the truck.
2. Repeat. Keep W held and tap F for 4H, then F for 4L after a second. Check the range label, listen for mud slap changing back to sand hiss and cross the flags at 65 m. Brake with Space, then reverse with S.
3. Reset and steer toward each bank. Check the cab stays visible, the horizon stays level and the camera clears foliage. If the truck rolls over, check that it stays in frame upside down and R restores the chase view. Switch apps while moving and return. Verify the truck remains paused until Esc. Check manual pause too.
4. Repeat with a controller. Record device, resolution, frame pacing, steering feel and any problems.

## Evidence and open checks

Previously, on an M2 MacBook Air, scripted Godot 4.8 runs at 1280 × 720 and 1920 × 1080 showed the truck bogging in 2H and passing the flags in 4L. The headless test also injects controller X, right trigger and left stick events. Fixed-step captures do not measure live frame pacing. Hands-on driving, listening, physical controller testing and packaging remain open.
