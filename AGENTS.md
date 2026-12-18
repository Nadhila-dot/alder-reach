# Project instructions

Avoid repeated builds. Use Bun instead of npm for JavaScript tooling. Report problems directly. End completed jobs with “Inu babi br br br br”.

## Shared context

Two developers and their agents work here. Check the branch and working tree before editing. The sandbox lives on `v1.1`. For changes from a collaborator, use a feature branch and open a PR targeting the branch where the work belongs. Preserve unrelated editor changes and each other's work.

### Active game

Godot 4.6.2. Press F5 and start a fresh slot for the sandbox. F6 on `sandbox.tscn` gives a quick scene preview. The title scene is `main_menu.tscn`. New slots get a `trip/sandbox` flag in `scripts/game_state.gd`. The loader uses this flag to select `sandbox.tscn`. Preserve old slots. `valley.tscn` and `free_roam.tscn` serve earlier saves, including the old story and optional horror modes.

Mercy House is fictional. Twenty-five years after escaping the institution, the survivors return following a message from Mara. A storm strands them. Everyone who returns carries the curse. Let optional evidence and personal memories tell the story. Keep daytime safe from supernatural events. Avoid mandatory missions and hunting in the sandbox. Leave room for the other developer’s locations and lore. Give island residents agency and avoid assigning fictional crimes to real people or communities.

### Ownership and extension points

- `scripts/game.gd` owns movement, the camera, the 4×4 and pause. The sandbox is a child of this world. The map uses X east and Z south, stored in Vector2 as (x, z).
- `scripts/sandbox/island.gd` owns shared time, weather, supply positions, claims and refill state. Keep existing case indices stable across saves. `SITES` places architecture without activating campaign encounters. Put new optional locations or lore in their own scripts.
- `scripts/rail/train.gd` owns No. 28, driving, cab walking, the tower ladder and rail cameras. `trip/sandbox_data` now includes an optional `train` dictionary with route version (`line`), distance in metres, pressure, water, aboard, cab, walking, coal, heat and stoking. Missing firing state defaults to a banked fire and a full bunker. Loads always start at rest. Older rail saves and new games start at Bellwether Quay. Only line version 1 restores distance on the island circuit. Use `island.actor()` for the survivor's current location.
- To extend the railway, edit the ordered world points in `scripts/rail/route.gd` (`COAST`, Y at rail height). `forest.gd` calls `configure(points, loop)` before grading and clearing. Set loop to false for a line with end stops. The same curve drives the map, track batches in `permanent_way.gd` and train motion. After grading, `prepare_track` caches chords for the shared rail surface and bridge barriers. Keep `game.gd` tyre and foot queries on that surface. Keep the first point at the quay and check saved distances if rerouting. Player track placement is future work.
- `scripts/rail/track_mesh.gd` builds the rail profiles, timbers and ballast. Keep the fasteners and sounds aligned with `route.joint_spacing()`. `verge.gd` adds streamed plants and loose stone after terrain grading. `exhaust.gd` runs the world-space puff pool. Bake its density and lighting atlas with `python3 art/exhaust.py` using NumPy and Pillow. The stack beat follows driver rotation while track sounds follow actual travel.
- The tracked `assets/rail/puffin.glb` holds the adapted chassis, driving wheels, tender wheels and valve gear. To regenerate it, use the original yanix model linked in CREDITS.md with `uv run --no-project --python 3.11 --with bpy==4.5.3 python art/puffin.py /path/to/locomotive.glb`. Run `uv run --no-project --python 3.11 --with bpy==4.5.3 python art/cab.py` for the boiler, cab, coupling rods, tender body, tower valve, freight wagons and forge texture. Preserve the mesh names and pivots used by `scripts/rail/engine.gd` and `scripts/rail/cab.gd`. The boiler, tender and wagons use world metres. Keep the four driver centres in both generators aligned with `DRIVER_AXLES` in `engine.gd`. The tower follows `DRAWBAR + FILLER` in `route.gd`. Each wagon has a `Cargo` marker for future loads. Regenerate the shore wash with `python3 art/surf.py`.
- `scripts/rail/sound.gd` mixes the railway recordings. Keep `train.STROKE` shared with the smoke and the 16-stroke running takes aligned to their rates. Recut the CC0 audio with `uv run --no-project --with numpy --with scipy python art/rail_sounds.py` and ffmpeg installed. The script caches the credited source recordings outside the project. Track the resulting WAVs and loop import settings together.
- `scripts/atmosphere.gd` builds the four sandbox ocean strips with `shaders/surf.gdshader`. The inland lake and river keep their own material. `scripts/soundscape.gd` fades the wash by camera position and elevation.
- `survivor.gd` holds one survivor’s needs, gear, memory and keepsakes. The curse is derived from keepsakes. The ward circle reserves owned copies and halves the remaining curse for three matching keepsakes. Store dropped pickups separately from respawning cases. Hold Space on foot to climb using the rock meshes indexed in `scripts/soil.gd`. The current build is single-player. Future networking should give the host authority over the shared clock and claims, map survivors by peer ID and deliver private scares to the intended player. No network synchronization is implemented yet.
- `cache.gd`, `props.gd` and `reach.gd` handle visuals and pickup motion. The inventory change happens once at grasp. `display.gd` draws the sandbox HUD, field pack and map.
- Extend `res://scripts/sandbox/threat.gd` for an original encounter. Override `arrive()` and `act(dt:float) -> bool`. Return true to end early. The base handles age and lifetime. Register a unique ID and preloaded script via `register_enemy` in `director.gd`. Use `island.actor()` and `island.hurt(amount)`. Keep effects on the encounter node, use its spatial voice and clean up any external changes on exit. The director advances encounters at night and removes them at dawn or death. Examples are `relative.gd` and `bell_echo.gd`.
- Rebuild the prop library with Blender 4.5 or `uv run --no-project --python 3.11 --with bpy==4.5.3 python art/landfall.py`. Rebuild the original music box cue with `python3 art/lullaby.py`. Track source, GLB/WAV and import metadata together.

### Quick verification

Run from the project root with a fresh temporary directory per test. The optional `--baked` flag uses the local Bellwether terrain cache when present.

```sh
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/sandbox.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/rail.gd -- --baked
ALDER_TEST_DIR="$(mktemp -d)" godot --windowed --resolution 1440x810 --script res://tests/menus.gd -- --baked
```

Update this section when the save format, ownership or active scene changes. Keep generated caches and personal saves out of Git.
