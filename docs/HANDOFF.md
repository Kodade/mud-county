# Mud County · orchestrator handoff

[Weekend events #4](https://github.com/Kodade/mud-county/issues/4) · [Controls](../README.md#feel-and-controls) · [Plan](PLAN.md) · [Design](../DESIGN.md)

## Resume development

The [v0.1.0 release scope](../CHANGELOG.md) covers M0–M4. M1 merged in [#7](https://github.com/Kodade/mud-county/pull/7), M2 in [#8](https://github.com/Kodade/mud-county/pull/8), M3 in [#9](https://github.com/Kodade/mud-county/pull/9) and M4 Weekend events in [#10](https://github.com/Kodade/mud-county/pull/10) (`59aaf18`). Check the current branch, [open issues](https://github.com/Kodade/mud-county/issues) and [plan](PLAN.md).

Run `scripts/accept.sh` with standard Godot 4.8 stable before edits and after integration. To isolate winch physics and delivery rules, run

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/recovery.gd
```

Use separate worktrees for independent workers. Review the full branch diff. Include the test plan, manual results and gaps in the PR. Leave releases and deployments for explicit approval.

## Sign a Windows release (maintainers)

Run **Sign Windows release** from `main` in Actions. Supply the release tag and the SHA-256 of the original Windows ZIP. Compare the hash in `SHA256SUMS.txt` with the local build before dispatching.

The workflow checks the ZIP hash, signs only `Windows/Mud County.exe` with Azure Artifact Signing and verifies its Authenticode signature and timestamp after repackaging. Download the signed ZIP from the run and compare its SHA-256 with the run summary. With release approval, replace the Windows ZIP, update `SHA256SUMS.txt` and the release notes, then verify fresh downloads. The workflow itself has read-only access to the release.

## Granite Creek preview playtest

1. Follow the [source launch instructions](../README.md#granite-creek-source-preview). Try entering after loading a job and after moving. Both should keep you in Recovery. Reset a disposable attempt and try again from Start.
2. Drive in 4L from the cab. Check that you can see the creek exit and pick a line through the mud over the hood. Repeat in chase. Compare the splash and tire sounds with the front and rear wheels entering the creek. Listen for the change from mud to rock on the climb.
3. Switch apps mid-drive and verify explicit resume. Retry from chase and check for a fresh cab start in 4L. Return from pause, then repeat from the overlook. Verify the saved job and Weekend bests in Recovery.

Record hardware, resolution, keyboard and physical controller results, listening setup and frame pacing separately from headless checks.

## M4 Weekend events playtest

Run a native desktop smoke test from source with `godot --path .` in a disposable profile. Repeat at 1280 × 720 and 1920 × 1080 with keyboard and physical controller. Follow the [driver guide](../README.md#weekend-events).

1. Try starting an event mid-recovery. Check the lock message and confirm choosing Recovery preserves the job. Save a stopped, detached job, reset and note your Recovery setup. Press V, select an event, change tires and start. Repeat with D-pad up, left/right, Y and A.
2. Wait in 4L. Expect zero time until you move. Press M or View mid-run and check the board freezes the clock. Close without restarting. Switch apps and verify explicit resume. Check the timer, prompts and chase view near signs, banks and the loaded bed.
3. Deliver by each route. Interrupt the stop on the landing, then hold still for a full second. Check the pump appears beside the landing once. Retry with R or Y and verify fresh cargo and a clear timer.
4. Leave the hill lane and steer back. Expect a failed run. Retry straight in 4L. In the bog, try reverse, a lane exit and a timeout on separate runs. Then finish in 4L. Check each result stays fixed until retry and failures never earn a best.
5. Repeat a slower run, then improve it. Return to Recovery and verify the pickup, map, setup and winch. Relaunch and compare all three bests. Load the original checkpoint and compare it with the saved job.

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

## M3 county routes playtest

Use a test account on the computer for save checks. A successful save replaces the previous valid checkpoint. Repeat at both M1 resolutions with keyboard and controller. Start M1 and M2 checks on stock tires with Mud Cut selected.

1. Press M while rolling. Confirm both trucks freeze and north stays up. Switch guidance with A/D and close with Esc. Drive the other route to verify free steering. Repeat with View, D-pad left/right and Start. Check that map inputs leave the range, locks and cable alone.
2. Reset, stop at Start and choose Sand Loop. Drive in stock 2H, easing left toward the west bend. Slow to about 10 mph through the ford. Check for drag and a depth near 9.4 in, then zero on dry sand. Follow the hints back to the flags. Verify **Hook pickup** and complete the M2 recovery. Check that guidance leaves the hook and load readable.
3. Select Mud Cut and repeat the stock climb. Record fuel and distance after ten seconds of throttle. Reset, stop and fit mud tires with M then T. Repeat with the same throttle and compare slip and progress. Try changing tires away from Start and verify refusal.
4. Straddle the western mud edge with one side on sand. Compare launches with L off and on. Try H in 2H, then in 4H. Check the front lock only engages in four-wheel drive, widens the turn and clears on cycling back to 2H. Check axle labels after each change.
5. In a fresh attempt, compare a hard bank impact with gentle braking. Check damage and acceleration. Reset, fit stock tires and hold throttle while bogged in 2H until fuel runs out and verify drive power stops. Reset and check full fuel, zero damage, unlocked 2H and unchanged tires.
6. Try saving while moving and while hooked. Expect refusal. Pull the pickup partway, detach and wait for both trucks to settle with the pickup short of the delivery zone. Record positions, guidance, range, tires, locks, fuel and damage. Save with M then K, quit, relaunch and press M then J. Compare readings and positions. Expect no cable or residual motion. Reattach, finish once and verify a completed job cannot replace the checkpoint.

## Evidence and open checks

**M4 headless acceptance** — The full `scripts/accept.sh` suite passed with Godot 4.8 stable, including M1–M3 regressions, Weekend rules and record tests. In `tests/events.gd`, one Godot process saved bests for delivery (18.43 s), hill climb (18.38 s) and mud bog (8.20 s) in a temporary directory. A second process reloaded and verified all three.

**M4 native desktop smoke** — Both fixed-step Godot 4.8 runs on an M2 MacBook Air passed with zero errors. Scripted keyboard input at 1280 × 720 and simulated controller input at 1920 × 1080 each completed delivery (18.93 s), hill climb (18.32 s) and mud bog (7.83 s), then returned to Recovery. Minimum camera clearance above ground was 4.14 m in both runs. No physical controller was connected.

**M3 headless acceptance** — The full `scripts/accept.sh` suite passed on `9f87532` with Godot 4.8 stable, including M1 and M2 regressions, map controls and save recovery. Over 610 physics ticks in 2H, the stock truck advanced 31.23 m versus 37.85 m with mud tires and the rear locker engaged. One Godot process saved a 4.49 m partial pull in a temporary slot. A second resumed the job and recorded one delivery.

**M3 scripted captures** — Fixed-step runs with keyboard input and a simulated gamepad on an M2 MacBook Air at 1280 × 720 and 1920 × 1080 showed stock 2H completing Sand Loop through the 9.4 in ford to the flags, the winch under load and one delivery. On Mud Cut, the truck bogged in 2H and reached the flags in 4L.

**Still open** — Drive both routes and all events by hand with a keyboard and a physical controller. Record the device, resolution, driving feel, sound cues and real-time frame pacing. Fixed-step captures cannot establish live performance. Track [desktop archive](../README.md#download-and-play) checksum, extraction and launch results separately for each platform.
