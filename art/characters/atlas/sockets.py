"""Eye openings in the fixed reference cameras. Rays stop at the first 102 mm
depth plane in the frontal camera to exclude the back wall of the socket."""
from pathlib import Path
import bpy, sys, csv, math
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector
from mathutils.bvhtree import BVHTree
stage=Path(sys.argv[1])
bpy.ops.wm.open_mainfile(filepath=str(stage/'Finch-study.blend'),load_ui=False)
scene=bpy.context.scene
m=bpy.data.objects['Finch study'].data
tree=BVHTree.FromPolygons([v.co[:] for v in m.vertices],[f.vertices[:] for f in m.polygons])
with open(stage/'sockets.csv','w',newline='') as out:
    writer=csv.writer(out)
    writer.writerow(('view','point','x','y'))
    for i,view in enumerate(['front','oblique','side']):
        cam=bpy.data.objects['Lens '+str(i)]
        for eye in [0,1]:
            if i==2 and eye==0:continue
            ob=bpy.data.objects['Globe '+str(eye)]
            apex=ob.location+ob.rotation_euler.to_quaternion()@Vector((0,.0121,0))
            c=world_to_camera_view(scene,cam,apex)
            side='_l' if eye==0 else '_r'
            u,v=(c.x+i)*724,724*(1-c.y)
            writer.writerow((view,'pupil'+(side if i<2 else ''),round(u,1),round(v,1)))
            if i:continue
            f=362/math.tan(cam.data.angle/2)
            r=cam.matrix_world.to_quaternion()
            opening={}
            for x in range(round(u)-42,round(u)+43):
                rows=[]
                for y in range(275,343):
                    hit=tree.ray_cast(cam.location,r@Vector((x-362,362-y,-f)))[0]
                    if hit is not None and hit.y<.102:rows.append(y)
                if rows:opening[x]=rows
            for key,x in zip(('outer','inner'),(min(opening),max(opening)) if eye==0 else (max(opening),min(opening))):
                rows=opening[x]
                writer.writerow((view,key+side,x,(max(rows)+min(rows))*.5))
            for key,fn in [('upper',min),('lower',max)]:
                writer.writerow((view,key+side,round(u),fn(opening[round(u)])))
