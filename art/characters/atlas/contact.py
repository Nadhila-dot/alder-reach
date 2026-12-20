"""Cross-surface checks for the unrigged study, separate from skin self-intersections."""
from pathlib import Path
import sys
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

stage=Path(sys.argv[1]).resolve()
bpy.ops.wm.open_mainfile(filepath=str(stage/'Finch-study.blend'),load_ui=False)
skin=bpy.data.objects['Finch study']
coords=np.array([v.co[:] for v in skin.data.vertices])*1000

def tree(obj):
    return BVHTree.FromPolygons([obj.matrix_world @ v.co for v in obj.data.vertices],
                                [f.vertices[:] for f in obj.data.polygons])

outer=tree(skin)
for obj in bpy.context.scene.objects:
    if obj.type!='MESH' or obj==skin:
        continue
    print(obj.name, len(outer.overlap(tree(obj))), 'skin polygon contacts')
    if obj.name.startswith('Globe'):
        rel=coords-np.array(obj.location[:])*1000
        depth=12.1-np.linalg.norm(rel,axis=1)
        for mask,label in [(rel[:,1]>0,'anterior'),(rel[:,1]<=0,'posterior')]:
            print(label, np.sum(mask & (depth>0)), 'skin vertices inside sphere, maximum intrusion mm',
                  round(max(0.,np.max(depth[mask])),3))
