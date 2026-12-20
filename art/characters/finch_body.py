"""Fit the approved Finch source in metres, without regenerating the head or groom.
Blender 4.5.3 Python: finch_body.py <approved Finch.blend> <new output folder>
"""
from pathlib import Path
import sys
import bpy
import numpy as np
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import finch
from characters.check_finch import restore_tie

def ramp(x,lo,hi):
    t=np.clip((x-lo)/(hi-lo),0,1)
    return t*t*(3-2*t)

def bell(x,mid,width):
    return np.exp(-((x-mid)/width)**2)

def fit_armature(rig):
    # All joint axes in this rig are parallel at bind. Move both ends
    # together, including the entire finger tree at the wrist.
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bones=rig.data.edit_bones
    for side,sgn in [('L',1),('R',-1)]:
        for joint,dx,dy,dz in [('Arm',-.012,.002,.005),('Elbow',-.019,-.004,-.002),('Hand',-.017,-.009,-.003)]:
            b=bones[joint+side]
            for part in [b]+(b.children_recursive if joint=='Hand' else []):
                part.translate(Vector((sgn*dx,dy,dz)))
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.select_set(False)

def relax(coords,mesh,first,count,amount):
    # Low-pass only continuous cloth panels. Freeze the cut edges.
    # Keep the seam strips, piping, rivets and hardware out of the stencil.
    edges=np.empty(len(mesh.edges)*2,np.int32)
    mesh.edges.foreach_get('vertices',edges)
    pairs=edges.reshape(-1,2)-first
    pairs=pairs[((pairs>=0)&(pairs<count)).all(axis=1)]
    i,j=np.concatenate([pairs,pairs[:,::-1]]).T
    n=np.bincount(i,minlength=count)
    assert n.min()>0
    patch=coords[first:first+count]
    smooth=patch.copy()
    for _ in range(4):
        avg=np.stack([np.bincount(i,weights=a[j],minlength=count)/n for a in smooth.T],axis=1)
        smooth+=.55*(avg-smooth)
    patch+=(smooth-patch)*(amount[first:first+count]*(n>=4))[:,None]

def fit(ob):
    mesh=ob.data
    cloth=ob.name=='Outfit'
    template=ob.name=='BodyTemplate'
    coords=np.empty(3*len(mesh.vertices),np.float32)
    mesh.vertices.foreach_get('co',coords)
    v=coords.reshape(-1,3)
    x,y,z=v.copy().T
    a=np.abs(x)
    side=np.sign(x)
    if cloth:
        if len(v)!=116098:raise ValueError('The approved outfit panel layout has changed')
        # Soften the stacked procedural ridges, preserving articulation
        # at the crook of the elbow, knees and boot tops.
        relax(v,mesh,20815,28615,.69-.32*bell(z,1.098,.057))
        relax(v,mesh,918,19897,.53-.31*bell(z,.485,.09)-.19*bell(z,.24,.065))
    if ob.name in ('Hands','Expression'):
        arm=np.ones_like(a)
    else:
        arm=ramp(a,np.interp(z,[.85,1.,1.12,1.25,1.38],[.20,.18,.153,.146,.127]),
                 np.interp(z,[.85,1.,1.12,1.25,1.38],[.23,.21,.19,.194,.196]))
        arm*=ramp(z,.642,.687)*ramp(z,1.47,1.39)
        if cloth:
            groups=[g.name for g in ob.vertex_groups]
            # Use actual sleeve weights below the axilla, particularly
            # where the pouch overlaps the wrist in front projection.
            strength=np.array([sum(g.weight for g in p.groups if groups[g.group].startswith(('Arm','Elbow'))) for p in mesh.vertices])
            arm+=ramp(z,1.34,1.21)*(strength-arm)
    dx=np.interp(z,[.855,1.087,1.345,1.425],[-.017,-.019,-.012,0])
    dy=np.interp(z,[.855,1.087,1.345],[-.009,-.004,.002])
    dz=np.interp(z,[.855,1.087,1.345],[-.003,-.002,.005])
    v[:,0]+=arm*side*dx
    v[:,1]+=arm*dy
    v[:,2]+=arm*dz
    if template or cloth:
        # Bring the distal thigh into the knee, retain the medial calf
        # belly and ease the jeans back out above the boot collar.
        leg=ramp(z,.19,.32)*ramp(z,.94,.76)*(1-arm)
        center=.102-.006*ramp(z,.5,.89)
        taper=.067*bell(z,.58,.16)+.048*bell(z,.29,.079)
        v[:,0]-=side*leg*(a-center)*taper
        v[:,1]-=leg*(y-.017)*(.04*bell(z,.61,.18)+.038*bell(z,.316,.076))
        # The rest of the acromion follows the new socket. Redistribute
        # the sleeve cap outward with a shallow convex deltoid.
        cap=ramp(a,.118,.195)*bell(z,1.337,.086)
        v[:,0]+=.011*side*cap
        if template:
            # Slope the trapezius down to the acromion and settle the upper
            # arm under the sleeve. Keep the neck ring and hips untouched.
            v[:,2]-=.029*ramp(a,.045,.198)*ramp(z,1.278,1.413)
            v[:,1]-=.019*ramp(y,.050,.165)*bell(z,1.303,.098)
            v[:,0]-=side*.006*ramp(a,.135,.205)*bell(z,.822,.112)
        if cloth:
            v[:,2]+=cap*(.011+.005*(x<0))
            # Less loft under the crossed webbing. The yoke, strap
            # and pocket edges share one continuous displacement field.
            panel=(1.-arm)*ramp(z,.94,1.035)*ramp(z,1.437,1.343)
            v[:,1]-=panel*ramp(y,.019,.132)*(.014*bell(z,1.2,.147)+.006*bell(z,1.095,.09))
            v[:,0]-=panel*x*.032*bell(z,1.16,.115)
            # The old cut carried the fullest horizontal section all the
            # way out to the armhole. Round the side panels back towards
            # the ribs and let the front drape over the lower seam. Apply
            # this to the placket, scarf tails and webbing together.
            front=panel*ramp(y,.051,.125)
            dart=bell(a,.071,.047)
            side_panel=ramp(a,.073,.156)
            depth=(.012*dart*bell(z,1.246,.061)
                   +.006*bell(z,1.207,.066)
                   -.022*side_panel*bell(z,1.273,.072)
                   -.010*bell(x,-.082,.054)*bell(z,1.302,.084)
                   -.005*bell(x,0,.038)*bell(z,1.276,.071))
            v[:,1]+=front*depth
            v[:,2]-=front*(.009*dart+.004)*bell(z,1.274,.072)
            # Ease the high point along the armhole without touching
            # separate seams, fasteners or sleeve weights.
            relax(v,mesh,20815,28615,.52*front*bell(z,1.278,.076))
            # Taper the sleeve just above its turned cuff.
            x0=np.interp(z,[.89,1.08,1.29],[.265,.245,.208])
            y0=np.interp(z,[.89,1.08,1.29],[.019,-.013,-.01])
            sleeve=arm*(.095*bell(z,.988,.095)+.045*bell(z,1.21,.074))
            v[:,0]-=side*sleeve*(a-x0)
            v[:,1]-=sleeve*(y-y0)
            # Turn the cuff into the sleeve and reduce the boxy outer
            # corner at the seat. Transform stitching with its panel.
            cuff=arm*bell(z,.898,.047)
            v[:,0]-=side*.121*cuff*(a-.265)
            v[:,1]-=.121*cuff*(y-.016)
            v[:,0]-=side*.007*(1.-arm)*ramp(a,.124,.201)*bell(z,.818,.108)
            # Ease the sharp transition between the outseam and back hem.
            v[:,1]-=.006*(1.-arm)*ramp(-y,.04,.121)*bell(z,.957,.057)
            # Smooth the influence derivative across the elbow. Preserve
            # the welded underarm blend and independent accessory joints.
            for vert in mesh.vertices:
                h=z[vert.index]
                if not 1.013<h<1.166 or arm[vert.index]<.999:continue
                suffix='L' if x[vert.index]>0 else 'R'
                t=float(ramp(h,1.018,1.15))
                ob.vertex_groups['Arm'+suffix].add([vert.index],t,'REPLACE')
                ob.vertex_groups['Elbow'+suffix].add([vert.index],1.-t,'REPLACE')
    # The binding around the ponytail shares the garment material.
    if cloth:
        fixed=z>1.54
        v[fixed]=np.column_stack((x[fixed],y[fixed],z[fixed]))
    mesh.vertices.foreach_set('co',coords)
    mesh.update()

def main(source,dest):
    approved=source.parents[1]/'assets/characters/finch.glb'
    if not approved.is_file():raise FileNotFoundError(approved)
    dest.mkdir(exist_ok=False,parents=True)
    bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
    rig=bpy.data.objects['Finch']
    if rig.get('field_fit'):raise ValueError('Start from the unmodified approval checkpoint')
    rig['field_fit']=1
    fit_armature(rig)
    for name in ['BodyTemplate','Hands','Expression','Outfit']:
        fit(bpy.data.objects[name])
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Finch.blend'),compress=True)
    for ob in rig.children:
        if ob.type=='MESH':
            for mat in ob.data.materials:mat.use_nodes=False
    finch.export_meshes(rig)
    bpy.ops.object.select_all(action='DESELECT')
    for ob in [rig,*rig.children]:
        if ob.name!='BodyTemplate' and not ob.hide_render:ob.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(dest/'finch.glb'),export_animations=False,use_selection=True,
        export_copyright=finch.CREDIT,export_vertex_color='ACTIVE',export_texcoords=True,export_yup=True,export_skins=True)

    restore_tie(approved,dest/'finch.glb')

if __name__=='__main__':main(*[Path(a).resolve() for a in sys.argv[1:3]])
