# Mud County · M1 playtest

[Issue #1](https://github.com/Kodade/mud-county/issues/1) · [Controls](../README.md#feel-and-controls) · [Plan](PLAN.md) · [Design](../DESIGN.md)

Run `scripts/accept.sh` with standard Godot 4.8 stable. It imports the project, compares the same 10% slope with sand and mud tags, drives the main scene using input events and boots the game. Run `godot --path .` for the hands-on pass.

1. Hold W without steering. Watch the tires move under the fenders. The truck should bog around 31 m, with rear wheelspin, rising engine pitch and orange slip segments. Press R while stuck. Check for a stationary 2H restart with the camera behind the truck after releasing throttle.
2. Repeat. Keep W held and tap F for 4H, then F for 4L after a second. Check the range label, listen for mud slap changing back to sand hiss and cross the flags at 65 m. Brake with Space, then reverse with S.
3. Reset and steer toward each bank. Check the cab stays visible, the horizon stays level and the camera clears foliage. Switch apps and return. Verify the truck remains paused until Esc. Check manual pause too.
4. Repeat with a controller. Record device, resolution, frame pacing, steering feel and any problems.

## Evidence and open checks

On an M2 MacBook Air, scripted Godot 4.8 runs at 1280 × 720 and 1920 × 1080 showed the truck bogging in 2H and passing the flags in 4L. The headless test also injects controller X, right trigger and left stick events. Fixed-step captures do not measure live frame pacing. Hands-on driving, listening, physical controller testing and packaging remain open.

Keep M1 focused on handling. Leave winching and the map for later milestones.
