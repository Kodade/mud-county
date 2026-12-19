# Mud County

![Mud County. A cream and burnt-orange recovery truck crosses a flooded trail under mossy cypress trees.](assets/brand/repo-header.png)

Central Florida after an afternoon storm. A line of palmettos marks the edge of the sand. One front tire rides high on the ridge while the other disappears into dark water. The player should be able to read the ground before touching the throttle.

## Visual identity

- [Truck badge](assets/icons/mark.svg) — A square grille and two round lamps inside a county road shield. Leave at least one headlight diameter of clear space. The smallest icons drop the outer shield to preserve the cab silhouette.
- [Wordmark](assets/icons/wordmark.svg) — Heavy slab lettering inspired by a painted trail sign. Stack cream MUD over orange COUNTY, matching their widths. Below 150 CSS px use the truck badge with the name in plain type.
- [Cypress Crossing illustration](assets/brand/cypress-crossing.png) — Keep the winch, axle and both front tires visible. Place lettering in the dark trees on the left. Use the two-tone truck as a reference for an original, unbadged 3D model.
- The Ködade Arcade imprint sits above the title. Use the short tread pattern as a divider on the poster and trail guide. Keep it off gauges where it might look like a meter.

| Surface | Files | Use |
| --- | --- | --- |
| Repository | [Banner](assets/brand/repo-header.png) | 1600 × 500 at full README width |
| Link preview | [Social image](assets/brand/mud-county-social.png) | 1200 × 630 for large cards |
| Browser tab | [SVG](assets/brand/favicon.svg) · [16](assets/brand/icon-16.png) · [32](assets/brand/icon-32.png) | Simplified grille |
| App and home screen | [180](assets/brand/icon-180.png) · [192](assets/brand/icon-192.png) · [512](assets/icons/icon-512.png) · [1024](assets/brand/icon-1024.png) | Opaque square sources for platform masks |
| Driving | [HUD icons](assets/icons/hud/) | Drive, lock, winch, grip, water, fuel and waypoint |
| Menus | [Control icons](assets/icons/controls/) | Play, pause, restart, sound, muted, expand and close |

Godot imports the runtime files under `res://assets/icons/`. Use the individual white SVG textures at 24 logical pixels and tint with `self_modulate`. Keep their import settings with the source files. The [promotional folder](assets/brand/) contains a `.gdignore` so Godot skips the large illustrations, mockups and extra icon sizes. If a menu needs the painting, prepare a separate runtime texture and check its memory cost.

## Color

| Token | sRGB | Role | Contrast on pine |
| --- | --- | --- | --- |
| Pine | `#0E211B` | Page, cab and icon ground | — |
| Cypress | `#21372D` | Opaque display panels | — |
| Lichen | `#758971` | Gauge ticks, seams and empty segments | 4.5∶1 |
| Palmetto | `#B7C89C` | Secondary labels and engaged equipment | 9.4∶1 |
| Sand | `#FFE7B5` | Wordmark, cab roof and range readout | 13.9∶1 |
| Work orange | `#FA8739` | Truck paint, active route and selected gear | 6.9∶1 |
| Amber | `#ECBA58` | Caution and low fuel | 9.4∶1 |
| Creek | `#B6DBE7` | Water indicators and keyboard focus | 11.4∶1 |
| Stop | `#FF8376` | Overload and critical warnings | 7.0∶1 |
| Paper | `#F6F0DA` | Primary text and recovery sheets | 14.7∶1 |

Use pine ink on orange actions and paper maps. Keep lichen for outlines. Pair warnings with an icon and text. Back instruments with a solid panel so the sky and water cannot wash them out.

## Typography and spacing

| Role | Proposed family and fallback | Size / line height |
| --- | --- | --- |
| Job title and section headings | Roboto Slab 800, Georgia, serif | 32 / 38 px |
| Range and equipment | Barlow Condensed 700, sans-serif | 44 / 48 px range, 22 / 26 px labels |
| Directions and actions | Barlow 500 or 700, system-ui, sans-serif | 18 / 24 px |
| Speed, fuel, load and map labels | Roboto Mono 600, ui-monospace, monospace | 16 / 22 px |
| Ködade Arcade imprint | Barlow 700, system-ui, sans-serif | 12 / 16 px with 0.2em tracking |

Use tabular numbers and reserve width for units. The logo uses vector paths. UI font files are not bundled. Use engine or system fallbacks until local fonts and their notices are included. Keep runtime resources offline.

Use a 4 px grid with 8 px between icon and value, 16 px within a panel and 24 px between groups. Use 4–6 px corners, a single strong left-edge marker for the active group and simple printed lines on the map.

## The first trail · M1

**Terrain** — Give compact sand a pale, broken surface with grass at the edges. Make wet sand darker and keep the tire lines crisp. Soft mud has rounded ridges, deeper tracks and a low sheen. Shallow water reflects the sky in fragments. Let cypress knees, saw palmetto and a visible high-water line establish scale. Keep the horizon low and the changes in elevation local to the ruts.

**Truck** — Use a single cab, short bed, cream roof, orange hood, exposed front winch and tall tires. Mud gathers on the tread and lower panels first. Show suspension compression relative to the fenders. Drive wheel rotation from the wheel state so a spinning tire can visibly outrun the truck.

**Camera** — Start in a high chase view. Leave enough trail visible to choose a line. Let the body roll while the horizon stays steady. When foliage blocks the view, move the camera closer without passing through the cab. Reversing and resetting must leave the driver oriented.

**Driver display** — Put speed and actual drive range in the lower left. Pair 2H, 4H or 4L with the corresponding plain-language label. Confirm a range change after the simulation accepts it. Show a short tire-slip cue and a change in engine note when the wheels spin. Keep the rut directly ahead clear.

## Recovery and route planning · M2–M3

![Illustrated Cypress Crossing recovery map with two routes, low-range display and winch load gauge.](assets/brand/recovery-guide.png)

The map, place names, controller prompt and readings are illustrative. This is a design reference for later milestones. Source the live map from the actual trail, prompts from current bindings and measurements from vehicle state.

- **M2 recovery** — Highlight a valid anchor with an open bracket. Once attached, draw the line from the fairlead to the actual anchor and show the winch panel at lower right. Identify slack, pulling and overload with words and distinct segment patterns. Hide the panel when detached. Clear both line and panel on reset.
- **M3 routes** — Use a paper map for route selection. Mark the truck with a directional arrow and the recovery target with a ring. Differentiate routes by line weight and dash length. Keep the map oriented north and the labels upright. Show the short muddy route and the longer sand route only where both exist.
- **M3 equipment** — Pair the driven-axle diagram with the active range. Name the locked axle explicitly. Add fuel and damage when simulated. Show distance and speed consistently in US customary units.

**Motion and sound** — Let tire noise change from sand hiss to mud slap. Winch pitch follows line load. Reduced motion removes camera shake, bob and heavy spray while preserving wheel travel and line position. Keep visual cues readable with audio muted. Pause on focus loss and require explicit resume.

## Granite Creek · source preview

Only this drive takes its cues from the Rubicon Trail in the Sierra Nevada. Break up pale granite with pine shadows, wet stone at the creek edge and dark ruts beyond the water. Give the driver a clear view of the far bank from the seat of an original, unbadged, boxy expedition wagon. Use the hood corners to judge width and keep instructions off the trail.

Let the driver hear the creek before reaching it. Match splash, tire noise and suspension knocks to wheel contact. Keep engine load audible inside the cab. In chase, let the driver see and hear each axle cross the water.

## Web page

1. **Desktop first** — Center a hero up to 1200 px wide with 32 px gutters. Reserve the left 40% for the badge, wordmark, premise and one primary action. Keep the orange truck and the rut on the right.
2. **Availability** — During development show the milestone and source link. Offer platform downloads only when verified builds exist. A browser edition at `mudcounty.kodade.com` depends on performance testing. Do not promise browser play yet.
3. **Phone** — Below 720 px stack the title, truck artwork and action with 16 px gutters. Crop from the shaded left side. Keep the full truck and waterline visible.
4. **Below the hero** — Explain choosing a line, selecting low range and making a recovery. Distinguish playable features from the roadmap. Show supported input devices, local saves, credits and the MIT license.
5. **Access** — Use named controls with at least 48 × 48 px targets. Add a 2 px creek-colored focus outline with a 3 px gap. Support controller and keyboard navigation in game menus. Return focus to the invoking control after closing help or settings.

## Visual checks

Inspect the grille at 16 and 32 px and the poster at feed size. In M1 compare the same slope on sand and in mud. Watch all four wheel contacts, verify the displayed range and reset with the truck stuck. Check camera clearance and legibility at 1280 × 720 and 1920 × 1080. Record which controller and hardware were actually tested.
