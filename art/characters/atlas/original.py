"""Render the saved pre-reset mesh on the same stage, without the clothing and groom."""
import sys
from pathlib import Path
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import study as s
import bpy
stage=s.source.parent
with bpy.data.libraries.load(str(s.source)) as (data,chosen):
    chosen.objects=['Features','Expression','Eyes']
for ob in chosen.objects:
    s.scene.collection.objects.link(ob)
    ob.hide_render=False
    ob.data.materials.clear()
    ob.data.materials.append(s.clay)
    for f in ob.data.polygons:f.material_index=0
import numpy as np,json
state=sys.argv[3] if len(sys.argv)>3 else "rest"
poses=json.loads((stage/(state+'.json')).read_text())
# X, Z, -Y in Godot. Convert rigid skin transforms back to Blender.
R=np.array([[1,0,0],[0,0,1],[0,-1,0.]])
for name in ['Features','Expression','Eyes']:
    obj=bpy.data.objects[name]
    obj.modifiers.clear()
    mesh=obj.data
    indices=[]; groups=[]; weights=[]
    for v in mesh.vertices:
        for g in v.groups:
            if g.weight>0:
                indices.append(v.index)
                groups.append(g.group)
                weights.append(g.weight)
    mat=np.array([poses[g.name] for g in obj.vertex_groups])
    co=np.empty((len(mesh.vertices),3),np.float32)
    mesh.vertices.foreach_get('co',co.ravel())
    p=np.column_stack((co@R.T,np.ones(len(co))))
    moved=np.einsum('kij,kj->ki',mat[groups],p[indices])*np.array(weights)[:,None]
    posed=np.column_stack([np.bincount(indices,weights=col) for col in moved.T])@R
    mesh.vertices.foreach_set('co',posed.astype('f').ravel())
    mesh.update()

s.studio()
