"""Adapt yanix's Locomotive (CC BY 4.0, see CREDITS.md) for Bellwether.
Supply the original downloaded locomotive.glb as argv[1]. All parts export
in metres with +Y toward the front. Godot drives the pivots and instrument panel.
"""
import bpy as b, bmesh, sys
from pathlib import Path
from mathutils import Vector, Matrix
from math import pi
b.ops.wm.read_factory_settings(use_empty=True)
source=Path(sys.argv[1]) if len(sys.argv)>1 else Path.home()/'Downloads/locomotive.glb'
b.ops.import_scene.gltf(filepath=str(source))
# Align the main crank axle to the path origin. Re-centre the tender separately.
pieces={1:'Engine',0:'MainR',22:'MainL',4:'SlideR',20:'SlideL'}
for obj in list(b.context.scene.objects):
    if obj.type!='MESH':continue
    idx=int(obj.name.split('.')[1].split('_')[0]) if '.' in obj.name else -1
    if idx in (-1,2,21):
        # The water tank and rods are now built to fit the four-axle frame.
        b.data.objects.remove(obj,do_unlink=True)
        continue
    tender=idx in (3,7,8,9,10,11,12,13)
    transform=Matrix.Translation((0,4.43 if tender else -2,0)) @ Matrix.Rotation(pi/2,4,'Z') @ obj.matrix_world
    obj.parent=None
    obj.matrix_world=Matrix.Identity(4)
    obj.data.transform(transform)
    if idx==1:
        # Retain the UV-mapped chassis and valve gear below the side tanks.
        bm=bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z>1.51],context='VERTS')
        # Shorten the top of the axle casting so it clears the lower footplate.
        for v in bm.verts:
            if v.co.y < -1.88:v.co.z=min(v.co.z,1.354)
        bm.to_mesh(obj.data)
        bm.free()
    if idx in pieces:obj.name=pieces[idx]
    else:
        # Axis pivots are baked into the node translations. Skins retain their UVs.
        small=tender or idx in (6,16)
        coords=list(zip(*(v.co for v in obj.data.vertices)))
        center=Vector((min(axis)+max(axis))*.5 for axis in coords)
        obj.data.transform(Matrix.Translation(-center))
        center.z=.393 if small else .622
        if tender:center.x+=.13 if center.x>0 else -.13
        obj.location=center
        obj.name=('Truck' if tender else 'Pilot' if small else 'Driver')+str(idx)
        if not small:
            obj.location.y=1.58 if center.y>.8 else -1.58 if center.y<-.8 else 0.
            if center.y < -.8:
                last=obj.copy()
                last.location.y=-3.16
                last.name='DriverRear'+str(idx)
                b.context.collection.objects.link(last)
    obj.data.materials[0].name='SmokedSteel'
for obj in list(b.context.scene.objects):
    if obj.type=='EMPTY':b.data.objects.remove(obj,do_unlink=True)
# Cab assemblies are exported independently by art/cab.py.
out=Path('assets/rail/puffin.glb').resolve()
b.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_animations=False)
