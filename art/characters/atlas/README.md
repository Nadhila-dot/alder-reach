# Finch independent clay study

Open `Finch-study.blend` in Blender 4.5 for the static bust. Lens 0 through Lens 6 use the same perspective as the saved renders. The separate inspection file under `previews/characters/bellwether/atlas/clearance` adds removable brows, lashes and grey eye markers. The production binding step reads the plain bust. Only the dressed rig goes into the playable GLB. The source is in metres, facing +Y, with eye height at 1.6 m.

## Reproduce the bust

Extract `human_base_meshes_bundle.blend` from the CC0 [Blender Human Base Meshes 1.4.1 archive](https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip) outside the project. The ZIP used here has SHA256 `811f43accbb31a88266d932f8f5563b2d13586fca0ba2693aad1f5fe582b3515`. Set BASE to that extracted file. Run from the project root. Every invocation of study.py writes a new Blender file and images to the chosen destination. Always use a fresh directory.

```sh
A=art/characters/atlas
OUT="$(mktemp -d)"
study_python() {
    uv run --no-project --python 3.11 --with bpy==4.5.3 python "$@"
}
study_python "$A/study.py" "$BASE" "$OUT/bust" --seven
study_python "$A/study.py" "$BASE" "$OUT/clearance" --gaze --brows
cmp "$OUT/bust/face.npy" "$OUT/clearance/face.npy"
study_python "$A/topology.py" "$OUT/bust"
study_python "$A/contact.py" "$OUT/bust"
study_python "$A/sockets.py" "$OUT/clearance"
study_python "$A/export_study.py" "$OUT/bust"
cp "$A/check_glb.gd.txt" "$OUT/check_glb.gd"
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script "$OUT/check_glb.gd" -- "$OUT/bust/Finch-clay.glb"
```

The generator starts fresh from the evaluated level-two body. It crops at the shoulders and solves the coordinates in fit.py in millimetres. Connected skin loops separate the lip returns. The eyes are 12.1 mm radius spheres. Separate stationary conjunctival surfaces intentionally run under skin at the corners. Only the crown builder comes from definition.py. The old corrective stack and facial skinning never run on the new mesh.

## Reproduce the comparison

The comparison relies on local review archives. The supplied target, archived rest transforms and earlier model stay out of the game. To re-render the original, run `study_python "$A/original.py" "$ARCHIVE/Finch.blend" "$OUT/previous"` with the original rest.json in ARCHIVE. For each render directory, join view0.png through view2.png with ImageMagick using `+append` into plate.png. Run trace.py on the bust directory with NumPy and Pillow installed. It reads the stored reference rows in the local birch/fit/contours.csv.

For this exact revision, `bash art/characters/atlas/boards.sh` assembles the previous, clearance and bust plates in the local atlas review directory. It needs ImageMagick, Arial Bold and the local reference/finch-target.png in the parent directory. The program checks identical skin coordinates and locks the hand-picked landmarks to this revision. Repick them from the actual renders after a change. Keep the camera settings fixed. See the [review](../review.md#finch-independent-clay-reconstruction) for limits of the measurements.

## Production binding

`art/finch.py --only finch` calls `install` from playable.py after the original body and clothing setup. Use the full donor command in the parent workflow for a full regeneration. The independent bust is the facial source. Edit it on a copy first. Preserve the names of the face, globes, rims and dental arches. Avoid running the old sculpt or landmark corrections on the installed head.

To bind the same head to an archived dressed source from before this change, set DRESSED to that Blender file. The current dressed source already has the new head. The script refuses to install it twice. Use the study_python shell function from above.

```sh
OUT="$(mktemp -d)"
study_python art/characters/atlas/playable.py "$DRESSED" "$OUT"
```

Review the new Finch.blend and finch.glb in OUT before updating the installed pair. The saved source keeps its material previews. Export skips BodyTemplate and disconnects preview shading in memory to preserve all four vertex colour channels. The engine assigns shaders by material name. Leave the GLB import UID unchanged.

The installation replaces Features and Eyes, keeps the nails in Expression and adds FinchDetail. It trims the bust to the collar and fits the hidden scalp to the hair. Each lid receives a per-column weight from its own socket opening. The lower row of teeth follows Jaw. See [the material layout](../../finch-material.md) for the channels.

### Verify in Godot

Use fresh test directories. The Metal command targets macOS. The comparison uses the local archive layout above and the full resolution frames written by the actual sandbox camera.

```sh
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/character_face.gd
ALDER_TEST_DIR="$(mktemp -d)" godot --headless --script res://tests/sandbox.gd -- --baked
take="$(mktemp -d)"
ALDER_TEST_DIR="$take" godot --windowed --rendering-driver metal --resolution 320x180 --audio-driver Dummy --fixed-fps 60 --script res://tests/character_fit.gd -- --baked --integrated
bash art/characters/atlas/game_boards.sh "$take"
```

## Matched playable portraits

Keep the locked bust as the input. The small local corrections in `playable.py` act once on a new copy during binding. The file also adjusts the exported hair cards in pairs, leaving the underlying guides, chart and visibility data available for editing. The eye chart and rig pivots are unchanged. The brow and lash preview in the independent bust still uses the study settings.

Run the following from the project root with the Blender Python function above. Set TARGET to the absolute location of the supplied three-view 2172 × 724 image. The capture script uses the game camera and a new isolated viewport. It saves the full skin transforms relative to the animated head. Avoid changing the game model between these steps.

```sh
A=art/characters/atlas
take="$(mktemp -d)"
ALDER_TEST_DIR="$take" godot --windowed --rendering-driver metal --resolution 320x180 --audio-driver Dummy --fixed-fps 60 --script res://tests/character_portrait.gd -- --baked
study_python "$A/portrait.py" "$take" --clay
study_python "$A/portrait.py" "$take"
bash "$A/portrait_board.sh" "$take" "$TARGET"
```

The Cycles renderer reads the indexed production GLB with its split normals, weights, colours and both UV sets. It reconstructs the materials in Blender using the source textures. Light directions, relative powers, background and cameras match the neutral Godot stage. The lighting models, ambient occlusion, hair transparency, iris response and shadow filtering differ between engines. Both clay views omit hair and clothing. All six columns use one crop per angle. The test leaves the quay lights and game settings alone.

`projected.csv` contains screen positions at the target resolution. The pupil is the projected central cap of the globe. The front eyelid margins are the first and last open pixels on the ray through that cap. Broad silhouette samples include the ear and neck. Use hand picks for occluded cheek and jaw boundaries. The local review keeps the poses, comparison, original picks, manual annotations and checkpoints under `previews/characters/bellwether/atlas/portrait`.
