"""Check the generated skin itself. Exclude contact of separate objects."""
import bpy,bmesh,sys
from mathutils.bvhtree import BVHTree
import numpy as np
from pathlib import Path
for folder in sys.argv[1:]:
    path=Path(folder)
    bpy.ops.wm.open_mainfile(filepath=str(path/'Finch-study.blend'),load_ui=False)
    m=bpy.data.objects['Finch study'].data
    bm=bmesh.new()
    bm.from_mesh(m)
    print(path.name,len(bm.verts),'vertices',len(bm.faces),'faces',
          sum(e.is_boundary for e in bm.edges),'boundary edges',
          sum(not e.is_boundary and not e.is_manifold for e in bm.edges),'non-manifold interior edges',
          sum(f.calc_area()<1e-14 for f in bm.faces),'degenerate')
    bm.free()
    m.calc_loop_triangles()
    tris=np.array([f.vertices[:] for f in m.loop_triangles])
    for label in ('base','face'):
        p=np.load(path/(label+'.npy'))
        tree=BVHTree.FromPolygons(p,tris,all_triangles=True)
        hits=[(a,b) for a,b in tree.overlap(tree) if a<b and not set(tris[a]).intersection(tris[b])]
        print(label,len(hits),'intersecting pairs')
        for a,b in hits[:4]:print('   ',p[tris[a]].mean(0).round(2),p[tris[b]].mean(0).round(2))
