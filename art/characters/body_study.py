"""Blender 4.5. Render the fitted body and the source clothing at the Godot audit lens.
Usage: python body_study.py Finch.blend <character_body.gd output> [--quick]
"""
import bpy, bmesh, sys, math, csv
import numpy as np
from pathlib import Path
from mathutils import Vector, Matrix
source, dest=map(Path,sys.argv[1:3])
bpy.ops.wm.open_mainfile(filepath=str(source.resolve()),load_ui=False)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=5
scene.cycles.use_denoising=True
scene.render.threads_mode='FIXED'
scene.render.threads=4
scene.render.resolution_x=480
scene.render.resolution_y=910
scene.render.resolution_percentage=65 if '--quick' in sys.argv else 100
scene.render.image_settings.file_format='PNG'
scene.world=bpy.data.worlds.new('Stage')
scene.world.color=(.054,.061,.079)
scene.view_settings.view_transform='AgX'
view=bpy.context.view_layer
cam=bpy.data.objects.new('Study',bpy.data.cameras.new('Ortho'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.data.type='ORTHO'
cam.data.ortho_scale=1.91
for o in list(scene.objects):
    if o.type=='LIGHT' or o.type=='CURVE':o.hide_render=True
for x,y,z,power,size in [(2,3,4,295,2.2),(-2,2,1.7,93,2.8),(-1,-2,3,256,2.)]:
    l=bpy.data.lights.new('Box','AREA')
    l.energy=power
    l.size=size
    ob=bpy.data.objects.new('Key',l)
    scene.collection.objects.link(ob)
    ob.location=(x,y,z)
    ob.rotation_euler=(Vector((0,0,1))-ob.location).to_track_quat('-Z','Y').to_euler()

def finish(name,color,dye=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    bs=tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(*color,1.)
    bs.inputs['Roughness'].default_value=.73
    if dye:
        a=tree.nodes.new('ShaderNodeVertexColor')
        a.layer_name=dye
        tree.links.new(a.outputs[0],bs.inputs['Base Color'])
    return m

stone=finish('Stone',(.35,.36,.36))

rig=bpy.data.objects['Finch']
obs=[o for o in rig.children if o.type=='MESH']
base=bpy.data.objects['BodyTemplate']
# The donor head, hair and hands never stand in for the playable head or hands.
bm=bmesh.new()
bm.from_mesh(base.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index!=0],context='FACES')
bmesh.ops.bisect_plane(bm,geom=[*bm.verts,*bm.edges,*bm.faces],plane_co=(0,0,1.451),plane_no=(0,0,1),clear_outer=True)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if abs(v.co.x)>.205 and .58<v.co.z<.89],context='VERTS')
# The reference under the donor hair has no upper back. Close this
# cutout for the anatomy review without ever editing the locked head.
# Back support at the lumbar curve, scapulae, trapezius and nape.
ring=[(1.005,.081,-.032,.04),(1.073,.114,-.052,.04),(1.127,.141,-.072,.05),
      (1.202,.164,-.091,.059),(1.27,.176,-.101,.059),
      (1.324,.196,-.106,.047),(1.372,.185,-.103,.051),
      (1.39,.146,-.083,.05),(1.408,.100,-.066,.048),
      (1.431,.051,-.048,.05),(1.46,.044,-.034,.051),
      (1.501,.039,-.031,.038)]
# Blend the hair cut edge into the nape before laying in the rear panel.
for v in bm.verts:
    x,y,z=v.co
    if z>1.2 and y<0 and abs(x)<.16:
        t=max(0,min(1,(z-1.34)/.105))
        v.co.y=max(y,-.069+.057*t)
        v.co.x=x*(1.-.61*t)
        v.co.z=z-.046*t*min(1,abs(x)/.085)
layer=bm.verts.layers.deform.verify()
prev=[]
for h,width,back,front in ring:
    row=[]
    for a in np.arange(48)*math.tau/48:
        x=width*math.sin(a)
        y=(front+back+(front-back)*math.cos(a))*.5
        vert=bm.verts.new((x,y,h))
        flex=float(np.clip((h-1.31)/.13,0,1))
        lumbar=float(np.clip((1.19-h)/.135,0,1))
        for name,w in [('Neck',flex),('Chest',1-flex-lumbar),('Spine',lumbar)]:
            if w>0:vert[layer][base.vertex_groups[name].index]=w
        row.append(vert)
    if prev:
        for i in range(48):bm.faces.new((prev[i],prev[i-1],row[i-1],row[i]))
    else:bm.faces.new(row)
    prev=row
bm.faces.new(prev[::-1])
bm.to_mesh(base.data)
bm.free()
base.hide_render=False
base.data.materials.clear()
base.data.materials.append(stone)

for f in base.data.polygons:
    f.material_index=0
    f.use_smooth=True
# Smooth only the low-density fitting geometry. The game meshes are
# untouched. Give both hands the same clay finish as the fitting shell.
sub=base.modifiers.new('Fit review','SUBSURF')
sub.levels=sub.render_levels=2
for ob in obs:
    if ob==base:continue
    if ob.name=='Hands':mat=finish('Hands skin',(.37,.175,.114))
    elif ob.name in ('Outfit','Expression','FinchDetail'):
        mat=finish(ob.name,(.21,.098,.051),ob.data.color_attributes[0].name)
    elif ob.name=='Features':mat=finish('Skin',(.37,.175,.114))
    elif ob.name=='Eyes':mat=finish('Eye',(.09,.07,.044))
    else:mat=finish('Hair',(.031,.014,.008))
    ob.data.materials.clear()
    ob.data.materials.append(mat)
with (dest/'joints.csv').open() as file:
    pose={row[1]:Matrix([list(map(float,row[j:j+4])) for j in (7,11,15)]+[[0,0,0,1]]) for row in csv.reader(file) if row[0]=='front'}
C=Matrix.Rotation(math.pi/2,4,'X')

def render(kind,angles):
    for name,yaw in angles.items():
        cam.location=(-5.7*math.sin(yaw),5.7*math.cos(yaw),.87)
        cam.rotation_euler=(Vector((0,0,.87))-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str((dest/(kind+'-'+name+'.png')).resolve())
        bpy.ops.render.render(write_still=True)

original={ob:ob.data.materials[0] for ob in obs if ob!=base}
def cloth(active):
    for ob in obs:
        ob.hide_render=(ob==base if active else ob.name not in ('Features','Eyes','FinchDetail','Hands','BodyTemplate'))
        if ob!=base:ob.data.materials[0]=original[ob] if active else stone
angles={'front':0.,'rear':math.pi,'left':-math.pi/2,'right':math.pi/2,'quarter':-.62}
if '--quick' in sys.argv:angles={'front':0.,'right':math.pi/2,'rear':math.pi}
cloth(False)
render('rest',{'front':0.})
# Replay recorded skinning deltas on a temporary copy of the source armature.
for b in rig.pose.bones:
    b.matrix=C@pose[b.name]@C.inverted()@b.bone.matrix_local
    view.update()
render('clay',angles)
if '--quick' not in sys.argv:
    cloth(True)
    render('cloth',angles)
