"""Isolated Finch retopology study, Blender 4.5.3 in background mode.
Usage: python study.py human_base_meshes_bundle.blend output_dir [--raw] [--seven]
"""
import sys
from pathlib import Path
import math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Quaternion

sys.path.insert(0,str(Path(__file__).resolve().parent))
sys.dont_write_bytecode=True
source=Path(sys.argv[1]).resolve()
dest=Path(sys.argv[2]).resolve()
dest.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.render.threads_mode='FIXED'
scene.render.threads=3
scene.render.resolution_x=scene.render.resolution_y=724
scene.render.resolution_percentage=100
scene.cycles.samples=24 if "--brows" in sys.argv else 12
scene.cycles.max_bounces=3
scene.cycles.use_denoising=True
scene.render.film_transparent=True
scene.render.image_settings.color_mode='RGBA'
scene.render.image_settings.file_format='PNG'
scene.world=bpy.data.worlds.new('Studio')
scene.world.color=(.18,)*3
def surface(name,grey):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    bs=mat.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(grey,grey,grey,1.)
    bs.inputs['Roughness'].default_value=.66
    return mat
clay=surface('Clay',.43)
def add(name,data):
    ob=bpy.data.objects.new(name,data)
    scene.collection.objects.link(ob)
    return ob
def points(me):
    p=np.empty((len(me.vertices),3),np.float32)
    me.vertices.foreach_get('co',p.ravel())
    return p.astype(float)
def place(me,p):
    me.vertices.foreach_set('co',np.ascontiguousarray(p,np.float32).ravel())
    me.update()
def load_head():
    with bpy.data.libraries.load(str(source)) as (src,dst):
        dst.objects=['GEO-body_female_realistic']
    body=dst.objects[0]
    scene.collection.objects.link(body)
    body.modifiers[0].levels=2
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    mesh=bpy.data.meshes.new_from_object(body.evaluated_get(dg),depsgraph=dg)
    bpy.data.objects.remove(body,do_unlink=True)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<1.34],context='VERTS')
    # Finish the bust at one height rather than leaving a sawtooth edge.
    for v in bm.verts:
        if v.is_boundary and v.co.z<1.365:
            v.co.z=1.34
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.clear()
    mesh.materials.append(clay)
    for f in mesh.polygons:
        f.use_smooth=True
        f.material_index=0
    mesh.name='Face and neck'
    head=add('Finch study',mesh)
    p=points(mesh)*[-1000,-1000,1000]-[0,0,1534.4]
    return head,p

def register(p):
    x,d,h=p.T
    return np.column_stack([.956*x,d-15.5,.915*h])

def build():
    head,p=load_head()
    np.save(dest/'base.npy',p)
    spheres=np.array([[32.8,120.2,0],[-32.9,121.6,0]])
    if '--raw' in sys.argv:
        q,centres=register(p),register(spheres)
    else:
        from fit import reconstruct
        q,centres=reconstruct(p,spheres,head.data)
    np.save(dest/'face.npy',q)
    place(head.data,q*.001+[0,0,1.6])
    for k,c in enumerate(centres):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=80,ring_count=72,radius=.0121,location=c*.001+[0,0,1.6])
        eye=bpy.context.object
        eye.name='Globe '+str(k)
        eye.data.materials.append(clay)
        if '--raw' not in sys.argv:
            # Static conjunctiva at the two ends of the fissure. The
            # spherical globe turns behind these short wet folds.
            from fit import conjunctiva
            patch=conjunctiva(k,c)
            patch.data.materials.append(clay)
        for f in eye.data.polygons:f.use_smooth=True
    if '--raw' not in sys.argv:
        # A clean dental arch, without any legacy skin or facial corrections.
        sys.path.insert(0,str(Path(__file__).resolve().parent.parent))
        from definition import dentition
        teeth=add('Crowns',bpy.data.meshes.new('Arches'))
        teeth.data.materials.append(clay)
        mesh=bmesh.new()
        mesh.loops.layers.color.new('Dye')
        mesh.to_mesh(teeth.data)
        mesh.free()
        dentition(teeth)
        # Separate the dental arches at rest inside the relaxed lips.
        jaw=teeth.vertex_groups['Jaw'].index
        # The reused arch is wider at the canines than this oral cavity.
        # Seat the crowns behind the inner tissue even at the gum line.
        for v in teeth.data.vertices:
            lower=v.groups[0].group==jaw
            x=abs(v.co.x)*1000.
            if lower:
                v.co.z-=.00165
                retreat=np.interp(x,[0,6,12,16,22],[2.31,2.54,2.9,2.9,5.55])
            else:
                v.co.z-=.00025
                retreat=np.interp(x,[0,6,8,14,17,20,23],[0,0,.78,2.42,2.44,3.7,5.1])-.63
            v.co.y-=.001*retreat
        teeth.data.update()
    return head

def aim(obj,point):
    obj.rotation_euler=(Vector(point)-obj.location).to_track_quat('-Z','Y').to_euler()
def studio():
    for i,(location,power,size) in enumerate([((.53,.62,2.08),11,.52),((-.56,.45,1.81),4,.5),((-.3,-.18,1.81),8,.24)]):
        light=bpy.data.lights.new(f'box{i}',type='AREA')
        light.energy=power
        light.shape='DISK'
        light.size=size
        ob=add(light.name,light)
        ob.location=location
        aim(ob,(0,.09,1.58))
    from lenses import VIEWS
    for i,(yaw,x,z,d,roll,pitch) in enumerate(VIEWS):
        cam=add('Lens '+str(i),bpy.data.cameras.new('Lens'))
        cam.data.angle=math.radians(11.78)
        center=Vector((x,d,z))
        cam.location=center+Vector((-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch)))*1.445
        aim(cam,center)
        cam.rotation_euler=(cam.rotation_euler.to_quaternion()@Quaternion((0,0,1),roll)).to_euler()
    scene.camera=bpy.data.objects['Lens 0']
    # Optional measurement view. Give the otherwise unpainted globes a
    # grey iris and pupil for testing occlusion and a fixation at two metres.
    if '--gaze' in sys.argv:
        from mathutils import Matrix
        iris=surface('Iris gauge',.087)
        pupil=surface('Pupil gauge',.014)
        for i in range(2):
            ob=bpy.data.objects['Globe '+str(i)]
            ob.data.materials.append(iris)
            ob.data.materials.append(pupil)
            ob.data.transform(Matrix.Rotation(-math.pi/2,4,'X'))
            ob.rotation_euler.z=math.atan2(ob.location.x,2.)
            ob.data.update()
            for face in ob.data.polygons:
                if face.center.y>.01048:face.material_index=1
                if face.center.y>.01192:face.material_index=2
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Finch-study.blend'),compress=True)
    for i in range(7 if '--seven' in sys.argv else 3):
        scene.camera=bpy.data.objects['Lens '+str(i)]
        scene.render.filepath=str(dest/f'view{i}.png')
        bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    subject=build()
    if '--brows' in sys.argv:
        from brows import groom
        groom(subject,surface('Fibre gauge',.072))
    studio()
