"""Project the posed GLB at the common plate scale. Hair is excluded from the skin outline."""
import csv, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from bpy_extras.object_utils import world_to_camera_view

def measure(folder,scene,camera,view):
    me=scene.objects['Features'].data
    tree=BVHTree.FromPolygons([v.co[:] for v in me.vertices],[p.vertices[:] for p in me.polygons],all_triangles=True)
    f=362/math.tan(camera.data.angle/2)
    rot=camera.matrix_world.to_quaternion()
    def ray(x,y):
        return tree.ray_cast(camera.location,rot@Vector((x-362,362-y,-f)))[0]
    label=['front','oblique','side'][view]
    with (folder/'projected.csv').open('a' if view else 'w',newline='') as file:
        writer=csv.writer(file)
        if not view:writer.writerow(['view','point','x','y'])
        def mark(name,x,y):
            writer.writerow([label,name,round(x+view*724,2),round(y,2)])
        eye=scene.objects['Eyes'].data
        for sign in [1,-1]:
            if view==2 and sign>0:continue
            suffix='_l' if sign>0 else '_r'
            # Optical axis intersects the globe at the centre of the iris chart.
            ring=eye.uv_layers['Finish'].data
            verts=[eye.vertices[l.vertex_index].co for l in eye.loops if (ring[l.index].uv-Vector((.5,.5))).length<.039 and eye.vertices[l.vertex_index].co.y>.112 and eye.vertices[l.vertex_index].co.x*sign>0]
            pt=world_to_camera_view(scene,camera,sum(verts,Vector())/len(verts))
            cx=pt.x*724
            mark('pupil'+(suffix if view<2 else ''),cx,(1-pt.y)*724)
            if view:continue
            gap={}
            for x in range(round(cx)-45,round(cx)+46):
                line=[]
                for y in range(273,342):
                    p=ray(x,y)
                    if p is None or p.y<.102:line.append(y)
                if len(line)>0:gap[x]=line
            with (folder/'aperture.csv').open('w' if sign>0 else 'a',newline='') as out:
                arc=csv.writer(out)
                if sign>0:arc.writerow(['eye','x','upper','lower'])
                for col,ys in gap.items():
                    arc.writerow([suffix[1:],col,min(ys),max(ys)])
            left,right=min(gap),max(gap)
            for key,x in (('inner',right if sign>0 else left),('outer',left if sign>0 else right)):
                mark(key+suffix,x,.5*(min(gap[x])+max(gap[x])))
            x=round(cx)
            mark('upper'+suffix,x,min(gap[x]))
            mark('lower'+suffix,x,max(gap[x]))
        for y in (231,310,367,416,475,510,539):
            xs=[x for x in range(724) if ray(x,y) is not None]
            if xs:
                mark('edge_l_'+str(y),min(xs),y)
                mark('edge_r_'+str(y),max(xs),y)
        if view==2:
            for key,y in [('glabella',266),('nasion',313),('tip',392),('upper_lip',449),('lower_lip',485),('chin',528)]:
                x=next(x for x in range(245) if ray(x,y) is not None)
                mark(key,x,y)
