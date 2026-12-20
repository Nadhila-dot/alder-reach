# Mercy House · Character rebuild

**Acting study in Godot.** Put Finch and Rowan shoulder to shoulder. A bell rings off camera. Finch darts her eyes toward it and starts to speak. Rowan looks at her first, holds his breath, then turns. Play it muted. The viewer should know who heard the bell first. This is an animation test, never a required story beat.

![Finch and Rowan in rain on the island](returnees-concept.png)

These are original concept images, generated with the [built-in image tool](prompts.md). Both adult survivors are playable from Settings → Survivor. The game models use the supplied anatomy and fitted workwear described in the [production workflow](#rebuild-and-review).

## Which reference decides what?

- **Use grounded human proportions.** Study the eyelid thickness, hairline and collar in [Frank Tzeng’s close views](https://frank_tzeng.artstation.com/projects/18ndRZ?album_id=97236), the differences between skin and cloth under directional light in [Yibing Jiang’s work](https://yibingjiang.artstation.com/projects/nYDQ4) and the worn edges and equipment weight in [Dustin Brown’s work](https://dustinbrown.artstation.com/projects/A9XeWW). The earlier concept sheets guide identity and palette. Keep the [Mixtape acting reference](https://www.creativebloq.com/3d/video-game-design/the-opposite-of-ai-slop-how-mixtapes-handmade-animation-builds-real-emotion) for the timing of a look or a pause. Keep camera movement, footsteps and input smooth.
- **Study hair in motion with Horizon Zero Dawn.** Compare [Arno Schmitz’s character work](https://arno.artstation.com/projects/EvmxA) with [Sven Juhlin’s Varl](https://svenjuhlin.com/projects/Z2DEG). [Hair artist Johan Lithvall](https://lithvall.artstation.com/projects/EDbk4) describes how grooming, rigging and shading worked together. For this island, the question is whether light gets through the hair at the temples and tips when the head turns.
- **Study clothing and posture with Red Dead Redemption 2.** Compare the [ensemble portraits](https://news.xbox.com/en-us/2018/09/07/meet-the-van-der-linde-gang-from-red-dead-redemption-2/) with [Rockstar’s scene gallery](https://www.rockstargames.com/newswire/article/9k1248838o1a1k/Screens-From-Red-Dead-Redemption-2). Give each survivor a recognisable stance and evidence of past use at the elbows, cuffs and straps. Keep their clothing contemporary and coastal.

## Sculpt to this sheet

![Front, profile and back hair and face targets](returnees-turnaround.png)

Use the **turnaround** for expression and hair direction. Preserve Finch’s supplied adult facial anatomy and natural body proportions. Use the rainy portrait for mood, light transmission and eye direction. Side, ear and accessory choices below follow the wearer's left and right if the concept views disagree.

| | Finch | Rowan |
| --- | --- | --- |
| Face | Narrow jaw, long cheek plane, freckles across the nose, tired green eyes. Left brow lifts first. | Broad cheeks, slightly offset nose bridge, notch in the left brow, uneven jaw stubble. One corner of the mouth tightens. |
| Hair | Off-centre part, chestnut waves gathered at the back with a rust binding. Keep the irregular forelocks, brass studs and a soft, separated fall clear of the hood. | Short tight curls with different radii and directions. Taper above the ear, recede slightly at the temples, soften the nape. Leave gaps in the beard along the cheek. |
| Movement | Leads with her chin. A loose strand crosses her cheek and comes to rest after her head stops. | Plants his weight over one heel. Has a small jaw shift, a quiet crown and a delayed pull from the weight of the bag. |
| From behind | Hip-length moss storm jacket, folded hood, rust scarf, worn right elbow and pouch on the right hip. A leather strap runs from the left shoulder to the pouch over a narrow belt. | Short indigo jacket, ochre knit and a repaired right shoulder. Strap goes from his **right shoulder to left hip** in every shot. |

## Build the hair first

Build the part, coverage and secondary motion in the head study. Use the same skinned meshes in that camera and in play.

1. **Groom on a scalp in Blender.** Draw the part, crown, cowlicks and growth direction by hand. Check the groom without materials from the back and in profile. Build individual tapered fibres with changing length, curl and spacing. Keep the scalp underneath, clear of the outer contour. Remove the shell and tube fringe from the replacement.
2. **Bake fibre detail for the game.** Make a small atlas per hairstyle with opacity, root-to-tip distance, direction and depth. Lay it over curved, tightly trimmed mesh strips called hair cards. Vary width, depth and angle. Let fine fibres overlap across strips so players never see a strip edge or a repeating bundle. Use separate sparse pieces for the part, brows, lashes, sideburns and lit flyaways. Keep the part visible from above.
3. **Light the fibres.** Use the strand direction for a moving highlight, darker roots and restrained transmission against sky or torchlight. Compare alpha cutout and coverage with the game's actual antialiasing settings. Preserve fine coverage in the mipmaps. Test against white surf and black trees for shimmer, bright fringes, gaps and shadow noise. Reserve the fine outer layer for nearby actors.
4. **Move the ends independently.** Start Finch with six short guide chains for the two temples, two sides and two rear sections. Pin the roots. Vary stiffness and travel. Keep ends out of the jaw, shoulders and hood with simple collision volumes. Rowan’s short curls mostly follow his head. Try slight motion at the tips only if it reads in play. Use the same island wind for both. Reset after a camera cut or teleport.

## Bodies and performance

![Outerwear and rear gameplay silhouettes](returnees-costume.png)

- Match the supplied Finch geometry at the ribcage, waist, seat and hands. Keep Rowan’s separate adjustment for stature and build. Compare both at equal camera scale.
- Retain the independent lid, eye, brow, cheek, jaw and mouth-corner controls. Check the lash line against the moving eye. Test the closed blink at full resolution.
- Fit real garment panels over moving shoulders and hips. Put compression folds at the elbow, hood and waist. Show where the pouch pulls the belt and where the bag presses down the jacket. Share the hand skeleton between pickup, steering and first-person poses. Keep inventory transfer on the existing grasp event.
- Start with three detail levels. At close range preserve lashes, parting and separate tips. At gameplay distance combine inner strips, shorten the shadow pass and retain the broken outline. At distance use simplified hair and the body pose only. Choose transitions by screen size. Compare turning shots for popping.
- **Targets for the M3**, using the same 1440 × 810 route, light and camera. Compare actors hidden, one nearby actor, then four. Aim for under 1 ms extra GPU time for the near hairstyle and 0.5 ms CPU for all four poses combined at the 95th percentile. Record frame time, visible triangles, overdraw and draw calls. Reduce stacked transparent pixels and shadow layers first. The existing headless pose test measures script work only.

## Delivery order for two developers

| Review | Art | Godot | What must be visible |
| --- | --- | --- | --- |
| 1 · Heads | Two neutral busts, distinct profiles, grooms and ear detail. | A fixed turntable with close, side, back and normal follow views. Switch between overcast, low sun and torchlight. | Capture each complete rotation without depth of field or grading. Reject a solid hairline, visible strips, repeated tubes or a bald patch behind an ear. |
| 2 · Acting | Facial shapes, hair weights, cheek and collar clearance. | Play the bell reaction, a fast 180° turn and a sudden stop at 30 and 60 fps. | Eyes lead. Hair settles without crossing the face or passing through a shoulder. Rowan's curls keep their shape. |
| 3 · Bodies | Fit each outfit and hand poses. Check front and back in silhouette. | Retarget walking, sprinting, scrambling, grasping and vehicle transitions. | Record the same beach to forest route from behind both survivors. Check feet, grip, hood, strap and camera clearance. |
| 4 · Integration | Supply editable Blender sources, texture bakes, GLBs, import metadata and credits. | Profile one and four actors. Test the sandbox and rail scenes with temporary saves. | Compare in-engine clips with the sheets. Check each choice with the same slot. |

Work in separate character files and agree on the bone interface before changing the runtime. Keep the first review small enough to throw away a failed hairstyle without redoing a body. No story, save-format or networking changes belong in this pass.

## Finch body fit and locked portrait

The playable source is [Finch.blend](../Finch.blend). The existing full generator overwrites the accepted portrait and the body fit. Work from a copy of the current blend for new edits. To replay **this** fit use the earlier approval checkpoint under `previews/characters/bellwether/body/locked`. This is local, outside Git. Verify its files with `(cd previews/characters/bellwether/body/locked && shasum -a 256 -c ../approved.sha256)`. To roll back, restore only the paths that need reverting from the corresponding paths in that directory. Preserve any intervening edits.

```sh
review="$PWD/previews/characters/bellwether/body"
candidate="$(mktemp -d)/fit"
uv run --no-project --python 3.11 --with bpy==4.5.3 python art/characters/finch_body.py "$review/locked/art/Finch.blend" "$candidate"
python3 art/characters/check_finch.py "$review/locked/assets/characters/finch.glb" "$candidate/finch.glb"
```

[finch_body.py](finch_body.py) fits the posed donor, jacket panels, legs, arms and hands in one pass. It refuses an already fitted source. [check_finch.py](check_finch.py) compares the GLB buffers for the portrait, groom and ponytail tie, plus the joint data and inverse binds outside the arms. Keep shaders, maps and expression code unchanged. The decal covers the boot contact patch. The visual sole sampler in `foot_view.gd` uses the railway sleeper and ballast heights for Finch. Both actors use the supporting plane of the open flatbed or closed case while on top. The previous jacket is in the local `body/refit` checkpoint. The current script shapes the panels and strap together after the initial fit. The camera, car, walking controller and Rowan keep the continuous route surface.

For captures, use a new empty directory for each run. The windowed tests below are for a Mac with Metal. The two railway views use the normal on-foot orbit. The five field inspection views use the studio's 1.91 m vertical scale with a small downward angle for the grade.

```sh
study="$(mktemp -d)"
ALDER_TEST_DIR="$study" godot --windowed --audio-driver Dummy --rendering-driver metal --disable-vsync --fixed-fps 60 --script res://tests/character_body.gd -- --baked --cycles
uv run --no-project --python 3.11 --with bpy==4.5.3 python art/characters/body_study.py art/Finch.blend "$study"
field="$(mktemp -d)"
ALDER_TEST_DIR="$field" godot --windowed --audio-driver Dummy --rendering-driver metal --disable-vsync --fixed-fps 60 --script res://tests/character_body.gd -- --baked --rail --traverse
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/character_body.gd -- --baked --contact
ALDER_TEST_DIR="$(mktemp -d)" godot --windowed --audio-driver Dummy --rendering-driver metal --disable-vsync --fixed-fps 60 --script res://tests/character_body.gd -- --baked --rail --flatbed --movie
```

The studio script records global joint positions, projections and skin transforms. The Blender study replays the idle frame, temporarily fills the missing back beneath donor hair for the clay fitting view, and uses simplified materials for the clothing view. It never saves the study over the source. Walk and run frames use 60 Hz. The railway traverse records every third step at 20 Hz. The contact test measures five tread samples per boot each tick in both directions, including acceleration and braking.

## Rebuild and review

The editable sources are [Finch](../Finch.blend) and [Rowan](../Rowan.blend). Both use metres, +Y forward and Z up in Blender. For sculpting, save a separate working file first. By default the generator rewrites both sources and both GLBs. Append `--only finch` or `--only rowan` to the `art/finch.py` command to work on a single survivor. Transfer a manual edit into the generator or keep the edited file as your authoritative source before running it.

1. Start with the original [00amza GLB](../../CREDITS.md) and the textures in `assets/characters`. The loader checks the original disconnected UV islands and reads the mixed-unit blink data. A re-export of the donor can change those indices.
2. [faces.py](faces.py) keeps Finch’s face topology and UV islands, reconstructs the forehead and distributes the source blink between the upper and lower lids. [landmarks.py](landmarks.py) fits a shared displacement field to the skin, oral cavity, margins and expression pivots. [sculpt.py](sculpt.py) shapes Finch’s evaluated Blender surface before the cavity bake and export reduction. Measurements use millimetres above the 1.60 m eye plane and positive depth toward the nose. It carries the lash and brow roots with the skin. Rowan uses the same topology with a distinct jaw, nose, cheek and brow sculpt, a sewn nape and a separate painted complexion. The [materials guide](../finch-material.md) describes the maps.
3. [groom.py](groom.py) records editable `Groom guides` in Blender. A curve and its tapered ribbon share a path. Three layers carry coverage, volume and stray fibres. Finch has six two-joint chains, Rowan has short curls bound to the head. [waves.py](waves.py) sets the path for each long section. The 16-tile fibre atlas is synthesized from individual strand paths in [paint.py](paint.py). Edit the path definitions there or in the groom generator to reproduce an edit. Changing a guide in the Outliner alone does not regenerate its runtime ribbon.
4. [tailor.py](tailor.py) welds, repairs and subdivides the lowered bind shape. It cuts the clothes and fits the fabric before [wardrobe.py](wardrobe.py) adds cuffs, patch pockets, seams, hardware and bags. [boots.py](boots.py) builds the uppers, welt, lugs and lacing in millimetres before applying stature and the foot bind. Rowan has his own stature, shoulder width, torso, seat and limb proportions. Keep the original female reference hidden in `BodyTemplate`. It stays out of both exports.
5. Keep the dense face, hands and garments in the Blender file. [finch.py](../finch.py) reduces copies of Features, Hands and Outfit, removes coincident faces, limits weights and restores the full mesh data after export. Keep stitches as raised strips so they retain area during simplification. Export the armature and the eight skinned game meshes. Preserve the named joints, active `Dye` vertex colours, two UV sets, material names and at most four normalized influences per vertex. Additional joints are fine. The controller reads lengths from the rest pose. The current exports have 78 joints for Finch and 66 for Rowan.

Run from the repository root with Blender 4.5.3. The first command is needed only after a map change.

```sh
uv run --no-project --python 3.11 --with bpy==4.5.3 python art/characters/paint.py
uv run --no-project --python 3.11 --with bpy==4.5.3 python art/finch.py /path/to/beach_girl_bikni_lowpoly.glb
godot --headless --import
```

### Comparing shapes

Each export prints the transverse width of the smoothed form and cut fabric at the chest, waist, seat and knees. It excludes accessories and measures a narrow band in the common bind space, before the final stature adjustment. The knee measurement includes the space between both legs. These are reference measurements for this cut, never a required body type.

| Neutral pose | Donor width | Finch dressed | Rowan dressed |
| --- | ---: | ---: | ---: |
| Chest | 340 mm | 363 mm | 430 mm |
| Waist | 270 mm | 291 mm | 344 mm |
| Seat | 389 mm | 407 mm | 375 mm |
| Both knees | 327 mm | 364 mm | 377 mm |

Check the same-scale turn from both sides. Watch where the fabric clears the ribs, falls into the waist and rests on the hips. Inspect the top of the waistband at the deepest stride. A good static front view can hide a detached shoulder, bag strap or wrist in profile. Use the supplied game turnarounds to judge anatomy, material wear and weight transfer. Keep the island survivors' own costumes and identities.

### Gameplay evidence

Save a full set before changing the groom or rig. Keep the original captures out of the import path. Each run requires a new, empty directory. Omit `--studio` and `--field` to capture both sets. Omit `--movie` if you only need stills.

```sh
studio="$(mktemp -d)"
field="$(mktemp -d)"
ALDER_TEST_DIR="$studio" godot --rendering-driver vulkan --windowed --resolution 960x540 --fixed-fps 60 --audio-driver Dummy --script res://tests/character_audit.gd -- --studio
ALDER_TEST_DIR="$field" godot --rendering-driver vulkan --windowed --resolution 960x540 --fixed-fps 60 --audio-driver Dummy --script res://tests/character_audit.gd -- --baked --field --movie
for role in finch rowan; do
  ffmpeg -framerate 30 -i "$field/$role-%04d.jpg" -pix_fmt yuv420p -c:v libx264 -crf 17 -movflags +faststart "$field/$role.mp4"
done
```

The neutral views run the production controller. The clay override removes the hair to expose the head topology. The three crown views force each groom level with one fixed lens. For Finch, adjust the tucked sweep, loose fringe and rear waves separately in [waves.py](waves.py). Trace the short roots against the skull and check the loose ends against the cheek in profile. The roots project onto the head from outside the skull. Fit the loose temple sections separately from the roots and check their clearance over the cheekbone. Compare them in motion with the continuous layer behind the ear. A break in a strand against the face can mean the middle is passing through the skin. Check above the ear, at the part and behind the hood. The sparse outer layer cannot carry the silhouette alone. Compare the turn and bell action as well as the stills.

The field scene uses the sandbox’s own orbit camera, terrain height and walkability. It hides the HUD, freezes world simulation and scripts movement for repeatability. The movie approaches the case, orbits and cuts to the steepest suitable high point found in the forest search area. It plays at a fixed 30 fps. Use the separate profiler for wall time.

Test the 1.875 m/s walk, 3.35 m/s jog and 6.1 m/s sprint. Stride length and the fraction of each cycle spent on the ground change together. Keep foot travel during contact close to 0.82 m. Check the heel, toe and both sides of the sole against the ground. The stance shifts the pelvis toward the loaded leg and adjusts knee flexion on cross slopes. Test Shift on level ground, on a traverse and during release. Keep pickup timing in the interaction controller. Holding Shift slows motion to 1.55 m/s and lowers the camera and pose while preserving the standing collision envelope.

### Bellwether bank and moving portrait

Use [the bank test](../../tests/character_quay.gd) for the view past Finch toward No. 28, an inspection orbit and a blink sequence. It inherits the sandbox, capture dimensions, lighting marks and camera log from the lighting test. The portrait uses 240 frames at 30 fps. Finch looks toward a cue partway through. The two bank shots keep the normal camera. The subsequent detail views use inspection lenses.

```sh
for take in bank portrait; do
  out="$(mktemp -d)"
  ALDER_TEST_DIR="$out" godot --rendering-driver metal --audio-driver Dummy --windowed --disable-vsync --resolution 560x315 --fixed-fps 60 --script res://tests/character_quay.gd -- --baked "--$take"
  echo "$out"
done
ffmpeg -framerate 30 -i "$out/finch-%04d.jpg" -pix_fmt yuv420p -c:v libx264 -crf 16 -movflags +faststart "$out/finch.mp4"
```

Compare each take against its own earlier `lenses.csv` with `cmp`. The bank and portrait use the same saved camera marks for each revision. Neither test tries to infer exact coordinates from a screenshot. See the [local comparison](../../previews/characters/bellwether/index.html) and [review](review.md).

### Matched lighting and travel

[character_lighting.gd](../../tests/character_lighting.gd) loads the sandbox with the production actor and shaders. Capture the original first and use fresh, empty output directories after each change. Confirm the original and current stills have identical `lenses.csv` rows. If any differ, inspect camera, feet, sun direction, weather and viewport before using the pair. Start with `day-play`, `hill-play` and `cloud-face`. Compare the six lenses under all eight lighting conditions, the hillside and five frames of the pair. Check the boots, heel and side in the studio, then inspect rolling contact during the walk. Keep a list of remaining issues in [review.md](review.md).

```sh
stills="$(mktemp -d)"
travel="$(mktemp -d)"
ALDER_TEST_DIR="$stills" godot --rendering-driver metal --windowed --disable-vsync --audio-driver Dummy --resolution 1440x810 --fixed-fps 60 --script res://tests/character_lighting.gd -- --baked
ALDER_TEST_DIR="$travel" godot --rendering-driver metal --windowed --disable-vsync --audio-driver Dummy --resolution 1440x810 --fixed-fps 30 --script res://tests/character_lighting.gd -- --baked --travel
for role in finch rowan; do
  ffmpeg -framerate 30 -i "$travel/$role-%04d.jpg" -pix_fmt yuv420p -c:v libx264 -crf 16 -movflags +faststart "$travel/$role.mp4"
done
```

The travel pass drives velocity, yaw and pitch directly. It checks walkability on each moving frame and records the actual follow camera. Each 525-frame take covers the quay, hillside, trail and chapel. These are scripted shots. Use the profiling command below for frame timings.

To regenerate [stride.gd](../../scripts/characters/stride.gd), run `python3 art/characters/locomotion.py /path/to/07_01.amc /path/to/09_01.amc` with the [credited recordings](../../CREDITS.md). It checks the inputs and samples the stride at 32 phases. Keep the legs and boot pivots under the terrain solver. Check both characters with the sandbox stride fixtures after changing the last or retiming either take.

### Godot review

The first two commands write full-size PNG sheets into the ignored `previews/characters` folder. The next two write 30 fps JPEG sequences to fresh temporary directories. The bell cue is at 0.45 s. The full-length mode uses the same ground plane and camera for both characters throughout a turn, walk and sprint.

```sh
godot --windowed --resolution 960x540 --script res://tests/character_sheet.gd
godot --windowed --resolution 960x540 --script res://tests/character_sheet.gd -- res://assets/characters/rowan.glb
faces="$(mktemp -d)"
motion="$(mktemp -d)"
ALDER_TEST_DIR="$faces" godot --windowed --resolution 960x540 --script res://tests/character_study.gd
ALDER_TEST_DIR="$motion" godot --windowed --resolution 960x540 --script res://tests/character_study.gd -- --full-length
```

For the sandbox benchmark use a separate temporary profile and a windowed renderer. Run it on an otherwise idle machine. Check the route stills, sun, overcast, torch and night portraits alongside `samples.csv`. A zero GPU timestamp is unavailable data. The Metal backend here returned zero, so the M3 timing command uses Vulkan through MoltenVK. Playable defaults still use the project's normal renderer.

```sh
profile="$(mktemp -d)"
ALDER_TEST_DIR="$profile" godot --rendering-driver vulkan --audio-driver Dummy --windowed --resolution 1440x810 --disable-vsync --fixed-fps 60 --script res://tests/character_profile.gd -- --baked
```

The test uses a 1440 × 810 viewport at scale 1. Each configuration covers the same 120 camera positions in eight blocks. Each block has 24 warm-up frames and 15 timed poses. The order reverses between blocks to control for drift. Compare the median of per-frame GPU differences with hair visible and hidden. CPU P95 covers all four rig updates together, including foot queries and springs. World simulation, asset load, rendering and placement of the roots are outside that interval. Run the [sandbox, railway and menu regressions](../../AGENTS.md#quick-verification) with fresh profiles after a rig change.

Measure overdraw separately so the readback never enters the timed route. [The coverage check](../../tests/character_coverage.gd) uses the same five daylight camera marks for each survivor. Compare its `lenses.csv` rows with the daylight captures before interpreting the maps. The check isolates the survivor, renders a black control, then adds one unit of red per passing Wisp fragment. The normal depth-writing materials and the outer layer’s vertex expansion stay active. Filtering is off. A saturated image or a nonzero control fails the check.

```sh
coverage="$(mktemp -d)"
ALDER_TEST_DIR="$coverage" godot --rendering-driver vulkan --audio-driver Dummy --windowed --resolution 1440x810 --disable-vsync --fixed-fps 60 --script res://tests/character_coverage.gd -- --baked
```

Read the reported mean over pixels touched by the blended layer. This includes fully transparent texels that still execute its shader. The probe does not measure opaque card work, failed depth tests or helper lanes. See the [current results and review](review.md).

### Finch registration

[character_fit.gd](../../tests/character_fit.gd) takes three head-relative views of the same idle frame at Bellwether Quay. Use the same player settings for both passes. The angles and framing were estimated from the supplied sheet. Run from the project root.

```sh
folder="$(mktemp -d)"
ALDER_TEST_DIR="$folder" godot --rendering-driver metal --audio-driver Dummy --windowed --disable-vsync --resolution 560x315 --fixed-fps 60 --script res://tests/character_fit.gd -- --baked
magick "$folder/finch-front.jpg" "$folder/finch-oblique.jpg" "$folder/finch-side.jpg" -resize 724x724 +append -quality 98 "$folder/game.jpg"
```

For an optional soft-light study, use a fresh folder and append `--soft` after `--baked`. This adds fill, sets native internal resolution and uses 4× MSAA for inspection. For a geometry inspection, append `--soft --clay` to the baked capture command. This hides the groom and outfit and applies one neutral material to the visible meshes. Compare two clay passes under that same light. Use the default daylight run for the primary comparison. Verify matching camera logs before marking points. Keep the original reference, overlays and review images outside the game import path.

The [landmark table](finch_marks.csv) records manual picks in pixels from the top left of the whole triptych. Left and right refer to the screen. Copy the table to a comparison directory as `marks.csv`. Add the supplied sheet as `target.png` and the corresponding rendered strips named `original.jpg`, `second.jpg` and `game.jpg`. Run [measure.py](measure.py) from that directory with Python and ImageMagick. When comparing another sculpt, re-pick each changed point. The script measures and draws marked offsets. It does not detect features.

For the current matched quay shots, run [outline.py](outline.py) from the same directory with NumPy, Pillow and ImageMagick. Inspect the plotted lines before using the CSV. The colour thresholds assume the current sky and beach behind the profile. A new camera or weather condition will require a fresh check.

Finch’s [cheek and jaw sculpt](sculpt.py) uses a spline surface to control depth below the socket, followed by separate displacements at the far cheek, jaw angle and chin. Coordinates are millimetres relative to 1.60 m. Check both the projected cheek edge and the depth below the lower lip when moving the chin. A correct frontal width can still leave too much cheek in a three-quarter view.

Run [cheek_trace.py](cheek_trace.py) beside `outline.py` with the same files. Inspect `cheeks.jpg` against `cheeks.csv`. Cyan follows the supplied reference and gold follows each Godot silhouette. Only the visible arc below the ear in front and the far cheek at three quarters are sampled. A five-row median suppresses isolated strands. Check the start and end manually, especially if the hair, light or collar changes. These are horizontal screen distances at the captured framing.

### Finch facial finish

[definition.py](definition.py) follows the broad head sculpt in [studio.py](studio.py). Work on the evaluated face before baking cavity visibility. The orbital pad, alar wall, lip return and jaw angle use millimetres in the same space as [sculpt.py](sculpt.py). Both the lash roots and the lids receive the opening correction. The lower lip folds back across the seam, so use the donor UV chart to distinguish the inner lower lip from the upper lip before editing jaw weights. Recheck these bounds after any UV change.

Add the crowns to Expression after the facial warp. Each arch has paired central incisors, lateral incisors, canines and first premolars. The upper row follows Head and the lower row follows Jaw. Inspect the edges with the face hidden and then show it again to check tooth exposure at rest, at full closure of the eyelids and with the jaw open. Check the wet line under grazing light in the game. See the [three views and remaining differences](review.md#finch-lids-jaw-and-teeth).

### Fitting Finch’s mouth and eyelids

[planes.py](planes.py) runs after the main sculpt and [definition.py](definition.py). It shapes the cheeks and jaw, projects the nose onto a rounded tip and paired wings, then hollows the nostrils. The original face loops retain their UVs and weights. Fit the upper and lower lip edges separately using the Jaw influence. Keep the atlas island for the oral lining behind both dental arches. A dark fleck on a front tooth can indicate a crossing of the lining and enamel. Inspect it with the jaw open as well as at rest.

Generate the tapered lashes after the lids have their final shape. Lower roots interpolate the skin weights at the point of contact. Upper roots use the 15.4 mm blink travel from the rig and the tips roll down farther. Check closure from the front and in profile if that travel changes. See the [matched views and limitations](review.md#finch-facial-planes-and-blink).

### Playable Finch reconstruction

See [the clay workflow](atlas/README.md) to reproduce the independent head, camera plates and socket checks. The production generator installs this bust on Finch after the garment and groom setup. Older facial studies above document the retired skin. Keep the production source, study, generator, import and GLB together.
