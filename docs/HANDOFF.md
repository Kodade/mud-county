# Mud County · orchestrator handoff

[First recovery #2](https://github.com/Kodade/mud-county/issues/2) · [Controls](../README.md#feel-and-controls) · [Plan](PLAN.md) · [Design](../DESIGN.md)

## Resume development

M1 merged in [#7](https://github.com/Kodade/mud-county/pull/7). Check the current branch, [open issues](https://github.com/Kodade/mud-county/issues) and [plan](PLAN.md). Finish #2 before starting [M3 County routes](https://github.com/Kodade/mud-county/issues/3).

Run `scripts/accept.sh` with standard Godot 4.8 stable before edits and after integration. To isolate winch physics and delivery rules, run

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/recovery.gd
```

Use separate worktrees for independent workers. Review the full branch diff. Include the test plan, manual results and gaps in the PR. Leave releases and deployments for explicit approval.

## M1 playtest

Run `godot --path .` at 1280 × 720 and 1920 × 1080. Check HUD legibility and camera clearance at both sizes.

1. Hold W without steering. Watch the tires move under the fenders. The truck should bog around 31 m, with rear wheelspin, rising engine pitch and orange slip segments. Release W and press R while stuck. Check for a stationary 2H restart with the camera behind the truck.
2. Repeat. Keep W held and tap F for 4H, then F for 4L after a second. Check the range label, listen for mud slap changing back to sand hiss and cross the flags at 65 m. Brake with Space, then reverse with S.
3. Reset and steer toward each bank. Check the cab stays visible, the horizon stays level and the camera clears foliage. If the truck rolls over, check that it stays in frame upside down and R restores the chase view. Switch apps while moving and return. Verify the truck remains paused until Esc. Check manual pause too.
4. Repeat with a controller. Record device, resolution, frame pacing, steering feel and any problems.

## M2 recovery playtest

1. Press E at spawn. Nothing should attach. Drive straight in 2H until stuck. Release W, look for **Hook anchor** and press E. Hold Q for three seconds. Check that the line tightens to the post and pulls you uphill. Reset under load with R. Check that the cable and panel disappear and both trucks return to their starts.
2. Select 4L with two taps of F. Drive straight and brake at the flags. Crossing them alone should leave the job open. With **Hook pickup** showing, press E. Keep Space held. Hold Z briefly and check for **Slack**, a sagging line and increasing length in feet.
3. Pause with Esc. Try E and Q, release them and resume. The hook and length should be unchanged. Reel in until **Pulling**, then detach immediately with E. Check that the pull stops without awarding delivery. If **Overload** appears, pay out with Z to reduce tension.
4. Reattach while still braking. Expect fresh slack. Hold Q for about 3½ seconds, listening for the pitch to fall as load rises. Release Q and Space, then hold S to draw the pickup back into the white markings just before the flags. Check for **Pickup delivered**, automatic release and no new hook prompt. Reset and repeat with the [controller bindings](../README.md#feel-and-controls).

## Evidence and open checks

The standalone recovery test pulled the truck from 31.2 m to 36.0 m at the anchor. It checked capped overload, loaded detach, retry, one delivery despite zone re-entry and a second delivery after reset. It drives the recovery code directly. Verify main-scene inputs and feedback separately.

Previously, on an M2 MacBook Air, scripted Godot 4.8 runs at 1280 × 720 and 1920 × 1080 showed the truck bogging in 2H and passing the flags in 4L. The headless test also injects controller X, right trigger and left stick events. Fixed-step captures do not measure live frame pacing. Hands-on driving, listening, physical controller testing and packaging remain open.
