"""Export the static study only. The playable scene and its rig are not involved."""
import sys
from pathlib import Path
import bpy

stage = Path(sys.argv[1]).resolve()
bpy.ops.wm.open_mainfile(filepath=str(stage/'Finch-study.blend'),load_ui=False)
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    if obj.type=='MESH':
        obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(stage/'Finch-clay.glb'),use_selection=True,
                          export_format='GLB',export_normals=True,export_tangents=True,
                          export_animations=False,export_cameras=False,export_lights=False)
