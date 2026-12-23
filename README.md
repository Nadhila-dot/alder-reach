# Mercy House • Alder Reach v1.1

**The world forgot them. The island didn’t.**

Twenty-five years after escaping Mercy House, you return to Bellwether Island after hearing from Mara. A storm strands you on shore. Everyone who came back is cursed.

## Survival sandbox

Choose **Start** for a new single-player sandbox. Use **Load** to resume existing saves on their original routes. The sandbox has no mission gate. Explore on foot or drive the foundation’s 4×4. The first supply case is straight ahead, with the truck uphill. Check the field pack for a memory of the island.

Press **Tab → Game** in the sandbox to change graphics, daytime sky, survivor, title music volume, music playback and legacy horror. These choices share `preferences.cfg` with the title screen. Graphics and survivor changes take effect immediately. Switching between Finch and Rowan keeps your progress, stats and inventory intact. Sky changes during sunset or night take effect at dawn. Legacy horror only affects older free-roam saves.

| Input | Action |
| --- | --- |
| WASD, mouse, Ctrl | Move, look, sprint |
| Hold Shift on foot | Sneak with a lower stance and quieter footsteps. Your clearance through gaps stays the same. |
| C on foot, mouse wheel | Toggle first or third person. Scroll to zoom and move the mouse while stopped to orbit your survivor. |
| E | Open a case, then press again to take its contents. Also picks up loose items. |
| Space on foot | Jump. Move toward the open flatbed or a closed supply case and release movement over the top. |
| Move into a climbable rock or steep slope | Scramble up automatically |
| I, M | Open Inventory or Map directly. Press the same key or Esc to return to play. |
| 1, 2, 3, 4 in the pack | Show all items, keepsakes, supplies or the ward circle. On a controller, LB cycles categories. The keepsake view includes the survivor’s memory. |
| O | Reveal status values, shortcuts and the keepsake objective for five seconds. Hold to keep visible. On No. 28 this recalls the train guide and instrument readings. |
| Drag or WASD on the map | Pan when zoomed in. Use the wheel, pinch or + and − to zoom. |
| Click a map symbol or press E | Inspect a marker. Click a landmark, vehicle or water tower to locate it. Supply case selects the nearest available case. F centers the map on the player. Space resets the view. |
| Tab | Open Settings from play, Inventory or Map. Tab or Esc closes Settings. |
| Click or arrow keys | Select a stack in the pack |
| E or double-click | Bind one keepsake or eat a selected ration |
| R in the pack | Unbind the last keepsake. In the ward circle, click a filled socket to release that specific one. |
| X or right-click | Drop one loose item on foot. Press E outside the pack to retrieve it. |
| B | Eat one ration |
| F, Space, R | Enter or leave the 4×4, brake, recover to a road |
| Esc | Pause or resume. Click a menu item or use the arrow keys and Enter. |
| Esc, then C | View controls from the pause menu. Esc goes back. |
| Esc, then Backspace | Pause, then save and return to the menu |
| Enter after death | Wake on shore the next dawn with your keepsakes |

The dynamic HUD fades during exploration. Persistent mode shows values continuously. Minimal mode keeps danger warnings and nearby actions visible. In **Settings**, click **Game**, **Interface** or **Keyboard**, or use Q and E to switch categories. Use up and down to select a row. Use left and right to change a value, click a setting or drag a slider. To reassign a shortcut, click it or press Enter, then press a free key. Esc cancels rebinding. Backspace resets shortcuts while Keyboard is open. Interface and keyboard preferences live in `field.cfg` separately from journey slots.

With a gamepad, Y opens the pack, View opens the map, left stick click opens Settings and LB reveals the HUD. In Settings, use LB or RB to switch categories and the D-pad to select and adjust values. In the pack use the D-pad to select, A to use, X to drop, RB to release, right stick click to eat, and B to go back. On the map, use the D-pad to pan, LB and RB to zoom, A to cycle markers and X to reset the view. In the world, D-pad down eats a ration. The train keeps moving in the pack and map.

The island map keeps north at the top. With **Your position** selected, the red compass needle shows which way you’re looking. Select another marker to see its bearing and straight-line distance. Hover over a symbol for its name and distance. The map draws contours every four metres from the island’s graded terrain. Roads, track and markers use live game positions. With the Bellwether cache available, run `godot --headless --script res://art/field_survey.gd -- --baked` to rebake the shoreline and scroll textures.

Daylight lasts six minutes and night lasts four. Watch your hunger. Starvation costs health, while a full stomach restores it slowly. Food cases restock at dawn. There are three copies each of Tide, Ember and Pearl. The first seven keepsakes each remove 12 curse points. The last two remove two points each. Bind three of the same kind in the ward circle to halve the remaining curse. Bound items still count toward base protection and must be released before dropping. Less curse reduces supernatural damage and gives you longer breaks between encounters. Watch the Relative and keep away from the false bell.

The bow and shiv are collectibles only. Multiplayer, building, crafting and vehicle maintenance are future work. See [Shared context](AGENTS.md#shared-context) for development notes and the night encounter API.

## Bellwether Railway

Walk inland past the first supply case to Bellwether Quay. No. 28 is a compact 2-8-0 with four coupled driving axles. Its coal tender sits beneath the water tower. Press **F** at the side steps. Select forward with **3**, then scroll up to open the regulator. The red reverser and brass regulator stay where you set them while you walk, check the map or use your pack. The 1.10 km circuit appears on the map. Footsteps and 4×4 tyres ride over the sleepers and rail heads. Keep the line clear when parking the truck.

| Control | Action |
| --- | --- |
| F | Board or leave when stopped. Stand at the tower ladder to grab it instead. |
| Red reverser | Aim at the grip. Left-click for forward or right-click for reverse. Repeat the same click or middle-click for neutral. |
| 1 / 2 / 3 | Select reverse, neutral (coast) or forward from either camera. Reversing under power brakes to a stop first. |
| Wheel up / down or + / − | Raise or lower the regulator in either view. One wheel notch changes steam by 10%. Left-click the brass lever to open it, right-click to close it or middle-click to shut it completely. |
| WASD, mouse | Walk and look around the cab. Click the brake wheel, boost valve, whistle pull or fire doors. |
| E | Switch between walking and leaning out the driver's window. |
| M / I | Open the map or field pack. The train keeps moving. The map tracks No. 28 and shows the lever position and speed. |
| R | Toggle steam boost. At full pressure, half throttle gives about 17.5 km/h or 25 km/h with boost. Full throttle gives 35 or 50 km/h. The body tips outward through fast bends and settles as you slow. |
| Space | Shut the regulator, return to neutral and hold to brake. A tap releases the latched brake wheel. Hard braking can lock the drivers and throw sparks. |
| C / Hold Shift | Switch between the cab and an exterior orbit. Use Alt + wheel to zoom outside. Hold Shift at the window to look back inside. |
| H / G | Whistle or ring the bell. |
| X / T | Open the fire doors or shovel coal while moving. Each shovelful lowers the coal pile and raises fire temperature and steam pressure over time. |
| V while stopped | Fill water and replenish 12 shovels of coal under the quay spout. Elsewhere, use reserve water to bring a low tank up to 20%. |
| W / S on the tower ladder | Climb or descend. Use E at the top to refill a lined-up tender. Press F to descend automatically. |

Watch the cylinder drains vent as you pull away. The exhaust thickens under power and hangs over the track on bends. Listen for the change from wheel slip to a steady rumble and the paired strikes at each rail joint.

The large dial reads ground speed in either direction. The regulator window shows throttle percentage. The arrow beneath it shows direction, with N for neutral. The red graduation marks 35 km/h. Opening the boost valve lights the Boost indicator. Clockwise from the top, the four small gauges show steam pressure, water, fire and coal. Low pressure, low water and an empty coal bunker turn their readings red. In Minimal mode, press O to reveal the small gauges and controls.

The sandbox 4×4 uses a nickel speedometer with a 0–100 km/h scale. Its window shows high or low range (4H or 4L), with D, N or R for the direction of travel. Clockwise from the top, the small dials show wheel RPM, steering angle, pitch and roll. Positive pitch means nose up. L and R indicate the direction of steering or lean.

The centre lamp lights the track automatically at night. The flat wagon and open goods wagon follow the tender. Cargo handling is planned. Saves keep coal, heat, pressure, water and the current firing cycle. The engine loads at rest in neutral. Older route saves return to Bellwether Quay.

## Start from a fresh clone

1. Install Godot 4.6.2 and clone the project.

   ```sh
   git clone --branch v1.1 https://github.com/Nadhila-dot/alder-reach.git
   cd alder-reach
   ```

2. Import `project.godot` in Godot and let the editor finish importing the assets.
3. Press **F5**, start a trip and choose a save slot. The first trip generates the island locally. To cache it for faster starts, follow [Development](#development).

Godot includes everything needed to play with the tracked assets. The Blender generator and Bun tools are for asset editing. The menus play the Low Water theme unless an optional local track is installed.

To contribute, fork this repository, clone your fork, create a branch and open a pull request against `v1.1` for sandbox work. Collaborators with write access can push a branch directly. Commit source changes and any updated game assets together. Keep editor caches, builds and test recordings local.

## Earlier saves

The following campaign and free-roam controls describe legacy saves. The default sandbox skips the prologue, scripted investigation, wreck and hunt.

## Thirteen Vigils

When you start a new slot, press **E** on the prologue to play the extended campaign, or **K** for the shorter investigation. Both have three endings. Existing saves keep their original route. The choice only appears at first landfall.

The extended route interleaves thirteen night encounters with the investigation. Collect the chapel ledger, listen to the cassette in the kitchen and check both dressers. The bells above the stairs count down as you progress. After the fourth vigil you can go upstairs, after the ninth you can cross into the Unkept, and after the thirteenth you can complete the register.

- **J** shows the next action and **M** marks the destination. Use **N** to read your vigil archive and **A / D** to revisit pages.
- Press **Z** on foot near a marked clue or night encounter. At a prepared destination during daylight you can spend a ration to call dusk. You can also reach nightfall through normal play. Each night supports one completed vigil. Use your remaining time to prepare the next expedition or press **U** beside a camp with enough fuel to rest until dawn.
- **V** raises and lowers the mourning camera outdoors after you find it. Stand still and keep a shrine mask centred from 2–12 metres away until the exposure completes. Open **J**, then **V** for the album. Completing the set slows possession in the Unkept. The short route also includes this optional investigation.
- **The lost roll** is an optional mystery on the long route. After finding the camera, look for pink rings on **M**. Approach on foot, raise the camera with **V** and hold the figure in the centre. **N** then **V** brings up the eight frames. Each pair earns a salt knot or a spare ration if one is already tied. Develop all eight before signing for an extra line in each ending.
- Use **1, 2, 3** to play the memorial bells. Watch the highlighted keys or listen to the notes. Some melodies must be played backwards. **R** repeats the sequence and **Esc** leaves it for later.
- Follow the instruction during a face encounter. Keep the figure in sight or turn away, stay within eight metres and let the ring fill. Press **Z** to abandon the attempt. A cord must travel on foot. Getting in the truck breaks it.
- **C**, then **4** spends two dreamglass on a salt knot. It absorbs one outdoor strike. Sharing a memory in the Unkept also makes your trail easier for the watcher to follow.

## First trip

Press **E** for Thirteen Vigils, **K** for the short investigation or **F** for free roam at the prologue.

Choose **Start**, name your survivor and choose a route on the prologue. Use **P** to read the story from the title menu or replay it during a saved trip. Reading pauses survival and possession.

Search the red case at the wreck with **E**, then turn inland toward the road. The gold dot marks the 4×4. Follow the diamond to your current objective or press **M** to see the gold ring on the map. Approach a marked object and press **E** when its prompt appears.

Open **J** for the next action and a breakdown of your evidence. The journal checks each identity separately. If you hear the original recording before you have everything, the page lists only what you still need. You can return for missed clues without losing the names you restored.

- **C** opens the field kit. The three dreamglass from the wreck cover an Echo Bow and one body ward. The bound bow lets you track a white hart. Find the blue prints north of the boat, follow them on foot with **E**, and finish the spirit hunt for food and more glass. A new trail appears at dawn. Hot broth spends a log and a ration to restore warmth, food and health.
- Follow the trail or explore freely. Search the chapel register and inspect the kitchen table, camera and signed transcript. Use the far door to reach the infirmary. The first use of the traveler’s cot establishes shelter. A second use projects into the Unkept.
- A crafted ward automatically slows possession for one crossing. **T** offers to share a burden with Mara. Accepting relieves pressure but gives the Relative another memory. **X** recalls you and leaves a traveler behind. If Mara is with you, the game asks you to confirm first. To rescue someone, return to your cot in the Unkept and use **E**.
- The register requires a deliberate choice and confirmation. There are three endings. Each save keeps its decision and allows free exploration afterward. Start another slot to try a different choice.

The solo test uses a separate save directory under `Alder Reach/Mercy House`. It includes the kitchen, infirmary, and two remembered rooms. Co-op, additional village interiors and a larger campaign remain future work. The outdoors contains sudden sounds, pursuit and close-up scares. Story panels pause the simulation. Speech is presented in text with original synthesized sound cues.

![Alder Reach in Godot, looking up the forest road toward the ridge](previews/trees/after/ridge.jpg)

## Survive until dawn

Start a trip in daylight. You have three minutes to prepare, then two minutes of night. Each sunrise counts another night survived. The valley gets colder over successive nights. Press **M** to find the mint supply squares and amber camp symbols.

1. Stop near a crate, press **F** to get out, then **E** on foot to take one log, one ration and one dreamglass. Crates refill at dawn.
2. Find a second crate, then press **E** twice beside a camp to stack both logs. Each log burns for 65 seconds. The fire starts at nightfall. An orange tent marks a stocked camp.
3. Stay within the firelight to regain warmth and keep the visitor out. A well-fed survivor also heals there. The vehicle slows heat loss. An unheated night in the car can still kill you.
4. Eat with **B**. You can leave food in the camp pantry with **G**. If your backpack is empty, **B** at the same camp eats a stored ration.

Hunger, freezing and close encounters can cost health. At zero health, press **Enter** to restart the same day at dawn with fresh supplies. Saving and resuming a trip keeps the world clock, spent crates, camp stores and personal inventory. This version is single-player.

## Haunted sites

The fog thickens under trees and near old buildings. On foot, watch what moves when you turn away. The radio pairs distorted sounds with short captions. Hide the HUD with **H** to hide those captions too.

The music setting controls both layers of the score. The volume slider also controls the haunt sounds. Turning off the music leaves the original forest, vehicle and in-world effects audible.

## Exploring Bellwether

- The western meadow is just past the chapel. Look left at the fork for a stag in the grass. It turns its head and stays in the clearing.
- Follow the left road uphill to look out over the sea at High Pines. The two branches rejoin before the bridge.
- Follow the right road to see the sun through the cottonwoods along the lake. The wet wheel tracks and puddles continue through the forest.
- At North Crossing, drive over the timber deck, park just beyond the far rails and get out. Turn left toward the falls and follow the bank upstream. A low gravel shelf looks back across the rapids towards the bridge and cliffs.

## Play

After a local macOS export, open **release/Alder Reach.app** on Apple Silicon. Start a trip or load one of three slots. The loading screen requests the scene and any baked terrain in the background, then reports progress as Godot builds the playable world. Directly running valley.tscn in the editor regenerates the land unless you pass `-- --baked`.

Settings persist across sessions. The game saves every minute, when returning to the menu and on a normal exit. F3 cycles Golden hour, Midday, Overcast and Sunset.

Adaptive is the default on most machines. The 3D renderer uses a pixel budget and leaves the HUD and menus at display resolution. At 16∶9, Adaptive starts at 720p and Full at 810p. Both lower the budget after sustained slow frames and raise it after longer periods of spare capacity. Full can move between 720p and 1080p. Adaptive has one additional step down to 612p. At other aspect ratios, the same budget is distributed across the visible area. Smaller windows never render above native resolution.

Performance caps the scene at 720p and simplifies detail on foot. Low spec caps it at 612p with lighter materials, shadows and bilinear scaling. The other presets use spatial FSR when the scale falls below 89% in Forward+. Cinematic caps the scene at 1080p and enables TAA, four-cascade SDFGI, screen-space reflections and extra effects. It has the highest GPU cost.

For a sharpness check, launch with `godot -- --native-3d`. This keeps the selected preset’s lighting and detail, renders 3D at the window’s pixel dimensions, and bypasses automatic resolution changes. It can be expensive on a Retina display. Omit the flag to restore normal preset behavior.

| Input | Action |
| --- | --- |
| W A S D or arrows | Drive or walk. Hold S to reverse |
| Space | Brake |
| E | Interact on foot, use a door, take supplies, stoke a fire or close a reading |
| C / J | Field kit / mission journal |
| P | Read or replay the prologue |
| 1, 2, 3 | Craft or choose a numbered response |
| T / X | Offer to share a burden / recall from the Unkept |
| B | Eat a ration from your pack or the nearby pantry |
| G | Put one ration into the camp pantry while on foot |
| Enter | Retry at dawn after a death |
| F | Step out when stopped or get in near the car |
| Shift | Run on foot |
| Mouse | Look around |
| Scroll | Adjust chase camera distance |
| M | Expand the map |
| H | Hide or restore the display |
| R | Return with the car to the nearest road |
| F2 | Toggle Performance for this session and suspend Adaptive |
| F3 | Cycle lighting and remember the choice |
| F11 | Toggle full screen |
| Esc | Pause, release the pointer, or resume |
| Backspace while paused | Save and return to the menu |
| Q while paused | Save and quit |

The main loop runs about 760 m and the upper road about 313 m. The playable square spans 426 m per side. The gold line on both maps marks the valley edge. If you reach it head-on, reverse or hold **W** and steer with **A** or **D** to turn away.

Drive off either road to explore. The 4×4 rolls over low rocks and fallen logs up to 62 cm high. Aim straight up a steep bank and hold **W**. The speedometer shows **4L** when low range engages automatically. On the steepest climbs the truck crawls at about 9 km/h. Low range also works in reverse and on descents. Trees, tall boulders, deep water and sheer faces still block the way. Press **R** to return to the nearest road.

### Free roam and optional horror modes

Press **F** at the new slot prologue for free roam. Your slot remembers the route.

Select **Sites** in the Horror settings to visit five haunted locations. This mode contains sudden sounds, close-up jump scares and pursuit. The red marks on the full map show haunted places. The gold dot leads to the next keeper’s lamp. You can encounter the visitor in the car or on foot, even if you skip the lamps.

Choose **Settings → Horror** or press **N** while exploring. **Shift + N** cycles backwards. Free roam starts with horror off and remembers your choice across trips. Switch back to **Off** to restore the current sky and normal forest sounds.

| Mode | What happens |
| --- | --- |
| Eerie | Fog rolls in. Headlights or a hand torch light your way. Listen for a second pair of footsteps and watch the treeline. |
| Hunted | The masked figure follows you. It moves faster when your back is turned. Escape in the 4×4 or risk a brief jump scare with sound. |
| Mystery | Follow the keeper’s lamps from the fork to North Crossing. The figure keeps its distance. |
| Sites | Explore five marked places with local encounters, fog, audio, jump scares and the keeper’s journal. |
| All | Investigate the mystery while the creature hunts you. Includes jump scares. |

In **Mystery**, **All** or **Sites**, follow the gold marker. Stop by a lit lamp and press **E** to inspect it from the car or on foot. **J** opens the journal, **A/D** turn pages and **Esc** closes it. Reading pauses movement and the hunt. Each trip saves its own clues. Changing modes preserves your progress.

## Forest detail

From the western bend near the trailhead camp, drive north about 12 m, stop, press **F**, and walk back uphill on the left side of the road. Turn toward the parked car from under the first low oak to see the [backlit leaves](previews/forest/current/leaves.jpg). Walk up to the trunk to inspect the [bark and vines](previews/forest/current/roots.jpg). The uphill road has mixed-age conifers, fern colonies and exposed rock. See the [clearing](previews/forest/current/glade.jpg) and [forest floor](previews/forest/current/bracken.jpg).

Driving uses textured branch clusters with separate shadow geometry. It stops individual leaf selection, wind springs and drawing for the close foliage layer. The chase camera still checks woody branches and nearby rocks. The smallest herbs and curled ground litter are streamed in the detailed walking mode. Nearby patches use instanced geometry and unload outside a wider boundary. Large trees, terrain and collision stay resident.

On foot, the renderer selects individual leaves and fir needles near the camera. The following distances are measured in metres.

| Feature | Full detail on foot | Performance on foot |
| --- | --- | --- |
| Curved leaves and needles | Blend into clusters by 5.8 m | Blend by 4.55 m |
| Fine bark relief | Fade from 3.7 to 9.5 m | Same |
| Climbing vines | Fade from 5 to 11 m | Same |
| Extra sprays of foliage | Fade from 7 to 14 m | Off |
| Close rock relief and moss fibres | Fade from 4 to 16 m | Same |
| Fir branches to distant crown | 33–45 m | 29–39 m |
| Broadleaf branches to distant crown | 36–48 m | 31–41 m |

Driving uses the shorter transition distances. Each crown uses eight projections of its own detailed mesh. The shader blends neighbouring views as the camera moves. A two-channel normal map supplies light direction and the shader adds a warm response on backlit tips. Each tree retains its branch spine through the handoff. The renderer drops individual meshes when the whole crown is outside the view and movement margin. Ground materials and grass share a shade map derived from the positions of trees, stones and shrubs. Low woody growth follows slope contours, with gaps and colour changes driven by moisture and exposure.

Only some stones can grow moss. A stable hash of each stone's position gives it about a 7.8% chance on dry slopes and up to 18% near water. Surface orientation and local variation restrict the growth to patches. Grass and small plants use a soil mask that excludes rock footprints, exposed slopes and the bridge.

The leaf solver checks local tree groups after about 38 cm of camera movement, a 5 degree turn, a field of view change or a resize. It reuses six broadleaf batches and two fir batches. Fir shoots keep a single pattern at every distance so entire layers of needles cannot swap at a cell boundary. Four damped springs control wind response and each leaf bends around its stem. F2 also reduces distant geometry and lighting costs. To launch in that profile, pass `-- --economy` to the executable.

Regenerate the twig textures and coverage mipmaps with `bun tools/cottonwood.ts` and `bun tools/fir.ts` after changing the generator. It uses ImageMagick and Godot. Set `GODOT` to the executable path if it is unavailable on the command line. After changes to tree geometry or cluster textures, regenerate the two crown textures with `godot --windowed --resolution 128x72 --disable-render-loop --script res://tools/crowns.gd`. This needs a graphical device.

The sky uses a static cloud field. Lighting presets change the colour, coverage and sun direction. To regenerate the field, run `godot --headless --script res://tools/sky_map.gd -- /path/to/kloofendal_38d_partly_cloudy_puresky_4k.hdr` with the [4K HDR panorama](https://polyhaven.com/a/kloofendal_38d_partly_cloudy_puresky).

## Development

The entry scene is **main_menu.tscn**. The default playable scene is **sandbox.tscn**. The legacy campaign uses **valley.tscn**. The land script generates the road distance and height fields. The ground shader blends surfaces using those fields, slope, wetness, and tree cover. The forest script places vegetation and geological features, with reusable meshes from the botany script. The lake reflects the visible scene with a sky fallback. A denser section of the water mesh carries standing waves, foam and spray near the crossing. The ridge, waterfall lip and gravel banks use the same continuous surface that the player walks on. The falling water uses separate animated sheets. The water is animated procedurally. The current does not move the vehicle or the player. Reflections can change near screen edges, and the forest switches to simpler geometry at a distance.

The Survival node in `valley.tscn` owns the length of each phase and the locations of camps and supply drops. Store names are persistent save keys. Keep them stable when moving a marker. The four close encounters use different blocking and sounds, with each played once before reshuffling.

Edit the markers under `Haunts` in `valley.tscn` for the campaign or `haunts.tscn` for free roam. Each site grounds itself at its X/Z coordinates. Local +Z faces the door or approach. The outer radius controls the fog and sound falloff. A smaller trigger radius starts a sighting, hunt or ambush. A site rearms after four seconds at least two metres beyond its boundary. Canopy density deepens the fog and proximity changes the tempo. Assign a looping mono track for spatial sound.

Set `nightfall` and `stalking_distance` on the map’s Haunts node. A site’s `transmission` uses `SPEAKER|message` and plays once per drive through the valley. The Missing marker controls the rail positions and references the chapel and the clock. The geometry and encounters load separately from the terrain cache.

The Bellwether markers specify the hart’s route in scene order. The shore is cut after forest scatter to preserve the interior seeds. The export cache is `baked/bellwether.res`. The earlier valley cache is ignored. Launch from the main menu for the shipwreck opening. Direct scene loads retain the road start for terrain testing.

### Render caches and native forest streaming

Run `bun tools/build_native.ts` with Rust 1.87 or later on the target machine. The script builds the locked release crate in `native/forest` and installs the library and Godot manifest under `native/bin`. Restart the editor after replacing a loaded library. The extension plans resident vegetation, culls tree batches and packs the nearby leaf and needle instances. GDScript still owns the scene and the upload budget. It runs the original solvers on machines without the extension or with `--script-forest`. The macOS template and library are universal. Install the additional Rust target once with `rustup target add x86_64-apple-darwin` on Apple Silicon or `rustup target add aarch64-apple-darwin` on Intel before running the build script. Build the Windows library on Windows x86-64.

Rust also filters resident grass, meadow blades, small stones and understory before submission. It keeps the full patch bounds for Godot’s mesh LOD, reserves the next two metres of camera travel and only uploads a changed set of instances. If a shader’s fade distance changes, update `COVER_ENDS` in `scripts/forest.gd` and the corresponding visibility tests. Use `--full-patches` to compare with this filter alone disabled.

The native renderer also clips individual plants outside the camera view. It includes terrain displacement, bending, movement between scans and independent shadow casters. It packs changed tree, ivy, twig and pebble batches in Rust. After grading, it builds a terrain occluder below all four terrain detail levels and splits the sandbox water mesh into visible regions. The fallback uses the original water mesh, conservative terrain grid and script visibility checks. Restart the running game after replacing the native library.

Use `--distance-cover`, `--legacy-occluder` or `--whole-water` to isolate each change. To compare the new visibility checks, terrain occlusion and water batches in one scene at fixed camera positions, run the following command. The result measures drawing cost with a stationary camera, excluding movement and upload spikes. Use the presented route below to assess frame pacing.

```sh
ALDER_TEST_DIR="$(mktemp -d)" godot --windowed --resolution 320x180 --disable-render-loop --disable-vsync --script res://tests/render_route.gd -- --baked --quality=1 --compare-view --frames=40
```

The terrain bake also generates `baked/scenery.res` with 21 tree forms, their shadows, crown frames, branch bounds and the lake and ocean meshes. Use `godot --headless --script res://tools/bake_scenery.gd` to refresh just this file. The loader reads it alongside terrain and binds each world's height map after grading. Editor runs check the generators for changes and fall back to live generation. Pass `--live-scenery` to bypass it. Rebuild before export after changing the generators. Keep the generated files and the driver caches local.

After terrain or railway changes, run `ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tools/bake_rail.gd -- --baked`. This caches ballast and packed transforms for the track, sleepers, joints and bridges in `baked/track.res`. The game checks the final graded heights, route and generator version before using it. Missing or stale data uses live generation. The tower, train, saves and walking surface still use the live route.

With the Rust extension installed, the same command also bakes `baked/rail_light.res`. The experimental Cinematic option `--hybrid-light` uses the imported `shaders/rail_light.glsl` compute shader to combine sky visibility and terrain horizons with current sunlight in the opaque render pass. It needs Forward+ and a matching sandbox cache. Leave it off for the reference SDFGI lighting. The approximation still changes the colour of shaded surfaces. Import the project in the graphical editor before testing or exporting the shader.

Both export presets enable Godot's [shader baker](https://docs.godotengine.org/en/4.6/tutorials/performance/pipeline_compilations.html#shader-baker). Export with the target graphics API available. For Metal library compilation, verify that xcrun can find both metal and metallib. With just the command-line tools the baker can fall back to SPIR-V. Inspect the export log for skipped variants even on a successful exit. Godot keeps the device-specific pipeline cache on the player's machine. While the game loads, it creates the remaining streamed plant variants and draws the journal materials once offscreen. Compare first-open counters with and without `--skip-warmup`.

```sh
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/scenery_cache.gd
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/forest_index.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/ground_cover.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/rail_cache.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/streaming.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --windowed --resolution 320x180 --disable-render-loop --disable-vsync --script res://tests/render_warmup.gd -- --baked --route --quality=3
```

The route uses a 1920 × 1080 render target inside a small host window. Add `--retina` for 2940 × 1846. The quality indices are 0 Adaptive, 1 Full, 2 Performance, 3 Cinematic and 4 Low spec. Scripted runs hold the preset's starting resolution so frame-time differences cannot change the pixel count. Use wall-clock time for FPS and the headless checks for CPU costs.

For a presented run with the selected preset’s normal resolution behavior, use the normal Godot render loop and a fresh test slot per run. Adding `--disable-render-loop` forces a manual draw and swap for each sample. Keep the same draw mode on both sides of a comparison. The following loop spends two minutes at each of five locations per preset. The test reports wall-clock timings and the requested internal 3D heights at 1920 × 1080 output. Add `--native-3d` to require full-resolution 3D throughout. Each location needs at least 60 FPS on average and 99% of frame intervals strictly below 16.67 ms. With `--enforce`, a missed target returns exit code 2.

```sh
for preset in 0 1 2 3 4; do
  ALDER_TEST_DIR="$(mktemp -d)" godot --windowed --resolution 1920x1080 --disable-vsync --script res://tests/render_route.gd -- --baked --present --quality="$preset" --seconds=600 --enforce
done
```

Add `--circuit` to a presented run to follow the locomotive along the entire island circuit with no pauses between districts. The harness advances the train’s position by elapsed time to finish one lap in the requested duration. Omit `--seconds` to use the normal cruise duration. Shorter laps stress streaming and can exceed the playable speed.

For paired stills, run the next command twice with separate directories and the same preset. Use `--rail-views` for three third-person shots near the quay. The fixed simulation rate is only for captures. Remove `--fixed-fps 60` and swap `--capture` for `--frames=80` to time the offscreen route, `--diagnose` to isolate individual effects or `--compare-cover` to alternate whole and compacted patches in one scene.

```sh
captures="$(mktemp -d)"
ALDER_TEST_DIR="$captures" godot --windowed --resolution 320x180 --disable-vsync --disable-render-loop --fixed-fps 60 --script res://tests/render_route.gd -- --baked --quality=3 --capture
```

### Baking and export

After changing the terrain, road, or placement logic, regenerate the export cache with the bake script. From the project directory, with the Godot executable available as `godot`, use the following commands as needed.

```sh
godot --headless --import
godot --headless --script res://tools/bake.gd
godot --headless --script res://tests/traversal.gd -- --baked
godot --headless --script res://tests/foliage.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/horror.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/modes.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/survival.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/mercy.gd -- --baked
mkdir -p release
godot --export-release macOS "release/Alder Reach.app"
```

Omit `-- --baked` when testing live generation. The traversal test exercises movement, braking, steering, reversing, entering and exiting the car, recovery, and samples the centerlines of both roads. It also checks walking routes to the upstream shelf, lower riverbank, pool and west ridge. The last two views have foreground clearance checks. The terrain captures show those positions first. Run `tests/views.gd` with the graphical renderer for in-engine captures. Set `ALDER_VIEWS` to an existing folder to choose where the JPEGs are saved.

The foliage test checks camera clearance, reuse, wind stability and the F2 geometry reduction across 271 views. It also checks that distant shoots disappear, entering the car clears all batches, and stepping out restores them. Its timing numbers cover CPU selection only. Use the following for full-scene captures in the graphical renderer. Set `ALDER_VIEWS` to an existing directory first. Add `--economy` after `--leaves` for the same views in performance mode.

```sh
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --terrain
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --trees
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --leaves
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --oak
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --sunlit
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --bend
godot --script res://tests/views.gd --fixed-fps 30 -- --baked --broadleaf
```

For a live frame timing check, run the two commands below separately with a graphical display. Each run uses a 1920 × 1080 viewport, warms up for 65 frames, then times 240 frames of the same drive. The simulation advances at 1/80 s per frame. The reported frame rate comes from elapsed wall time. Other running games and GPU load affect these measurements.

```sh
godot --script res://tests/frame_time.gd --disable-render-loop --disable-vsync --windowed --resolution 128x72 -- --baked --manual
godot --script res://tests/frame_time.gd --disable-render-loop --disable-vsync --windowed --resolution 128x72 -- --baked --manual --adaptive --live-budget
```

To capture the tour, set `ALDER_MOVIE` to an empty output directory and run the graphical engine with `--script res://tests/tour.gd --fixed-fps 24 -- --baked`. It saves numbered 1280 × 720 JPEGs. The tour starts with a camera orbit, visits eight locations and uses the gameplay controllers within each shot. The fixed recording rate does not measure live frame rate.

## Render checks

Run these in the project directory with Godot on PATH or set `GODOT` to its executable for Bun. Use a fresh output directory. The renderer needs a display. The menu tests require separate, empty temporary folders.

```sh
bun tools/benchmark.ts "$(mktemp -d)" --forest --manual
bun tools/benchmark.ts "$(mktemp -d)" --timing-only --adaptive --vulkan
ALDER_TEST_DIR="$(mktemp -d)" godot --audio-driver Dummy --resolution 1280x720 --script res://tests/menus.gd
ALDER_TEST_DIR="$(mktemp -d)" godot --audio-driver Dummy --resolution 800x450 --script res://tests/quit_loading.gd
```

The benchmark also accepts `--economy`, `--gi` or the default Full preset. A zero in the GPU timing column means that the renderer did not supply a timestamp.

Local art review files, when generated, include `previews/trees/index.html`, `previews/trees/new/walk.mp4`, `previews/trees/README.md` and `previews/forest/index.html`. The repository includes selected stills.

[Source assets and licenses](CREDITS.md)

## Recreating the horror assets

Godot uses the committed GLB and WAV files directly. For an editable Blender studio scene and a new GLB, run the following from the project root with Blender 5.3. The optional last path keeps the studio scene outside the Godot import tree.

```sh
blender --background --factory-startup --python-exit-code 1 --python art/mercy.py -- ../Bellwether-Atelier.blend
python3 art/undertone.py
```

The story checks use isolated saves. Give each run a new temporary directory. Run the Godot editor import first on a fresh checkout. Omit `--baked` when the optional local terrain cache is absent.

```sh
for test in mercy negatives vigils horror survival; do
  ALDER_TEST_DIR="$(mktemp -d)" godot --headless --path . --script "res://tests/$test.gd" -- --baked || exit 1
done
```
