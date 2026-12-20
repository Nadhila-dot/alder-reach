"""Finch and Rowan source. Run with Blender's bpy 4.5 from the repository.
uv run --no-project --python 3.11 --with bpy==4.5.3 python art/finch.py /path/to/beach_girl_bikni_lowpoly.glb
"""
from pathlib import Path
import sys
import bpy
from math import pi
from mathutils import Quaternion
sys.dont_write_bytecode=True
ART=Path(__file__).resolve().parent
sys.path[:0]=[str(ART),str(ART/'characters')]
import returnee_base as base
from studio import Character,ASSETS
from faces import heads
from groom import groom

CREDIT='Adapted from Beach Girl Bikni lowpoly by 00amza (CC BY 4.0). Finch head from Blender Human Base Meshes 1.4.1 (CC0). See CREDITS.md.'


def export_meshes(rig):
    # Preserve the fitted source meshes and collapse only their export copies.
    originals=[]
    for obj in list(rig.children):
        ratio={'Outfit':.405,'Hands':.42,'Features':.79}.get(obj.name)
        if obj.name=='Features' and obj.data.materials[0].name=='FinchSkin':continue
        if ratio is None:continue
        originals.append((obj,obj.data))
        obj.data=obj.data.copy()
        bpy.context.view_layer.objects.active=obj
        obj.select_set(True)
        decimate=obj.modifiers.new("Gameplay",'DECIMATE')
        decimate.ratio=ratio
        bpy.ops.object.modifier_move_to_index(modifier=decimate.name,index=0)
        bpy.ops.object.modifier_apply(modifier=decimate.name)
        # Thin hardware can collapse to coincident faces. Clean the temporary
        # mesh before recalculating weights and reject persistent errors.
        if obj.data.validate():
            obj.data.update()
            if obj.data.validate(verbose=True):
                raise ValueError(f"Invalid export topology in {obj.name}")
        bpy.ops.object.vertex_group_limit_total(limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
        obj.select_set(False)
    return originals


def create(name,donor):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hero=Character(name)
    def bone(n,at,parent=None):hero.bones[n]=(hero.body(at),parent)
    bone('Hips',(0,.91,0))
    bone('Spine',(0,1.055,0),'Hips')
    bone('Chest',(0,1.204,0),'Spine')
    bone('Neck',(0,1.406,0),'Chest')
    bone('Head',(0,1.464,-.025),'Neck')
    bone('Train',(0,.96,.06),'Hips')
    bone('Bag',(-.165 if hero.male else .14,1.029,-.026),'Hips')
    bone('Scarf',(0,1.413,-.095),'Chest')
    bone('Strap',(0,1.297,-.117),'Chest')
    for k,side in [(-1,'R'),(1,'L')]:
        bone('Arm'+side,(k*.192,1.345,.008),'Chest')
        bone('Elbow'+side,(k*.245,1.087,.019),'Arm'+side)
        bone('Hand'+side,(k*.266,.855,-.022),'Elbow'+side)
        bone('Hip'+side,(k*.094,.909,0),'Hips')
        bone('Knee'+side,(k*.101,.496,-.018),'Hip'+side)
        bone('Foot'+side,(k*.103,.10,.002),'Knee'+side)
        bone('Hem'+side,(k*.112,.969,.014),'Hips')
    digits={}
    source=base.load(donor,digits)
    for key,(p,parent) in digits.items():
        if key[-2].isdigit():bone(key,p,parent)
    if not hero.male:
        # Keep the supplied 00amza albedo and tangent normal byte-for-byte.
        for image in source[-1]:
            target=ASSETS/('finch_'+Path(image.filepath).name)
            raw=image.packed_file.data
            if not target.exists() or target.read_bytes()!=raw:target.write_bytes(raw)
    heads(hero,source)
    groom(hero)
    from wardrobe import dress
    dress(hero,source)
    rig=hero.armature()
    if name=='finch':
        from atlas.playable import install
        install(rig)
    originals=export_meshes(rig)
    bpy.ops.object.select_all(action='DESELECT')
    for item in [rig,*rig.children]:item.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(ASSETS/(name+'.glb')),export_animations=False,use_selection=True,
        export_copyright=CREDIT if name=='finch' else "Adapted from Beach Girl Bikni lowpoly by 00amza (CC BY 4.0). See CREDITS.md.",
        export_vertex_color='ACTIVE',export_texcoords=True,export_yup=True,export_skins=True)
    for obj,original in originals:
        reduced=obj.data
        obj.data=original
        bpy.data.meshes.remove(reduced)
    hero.sources(source[-1])
    if not hero.male:
        materials={n:base.material('Reference'+n,source[-1],.55) for n in ('Portrait','Hair','Iris')}
        template=base.template(source,materials)
        template.hide_set(True)
        template.hide_render=True
        template.parent=rig
        template.modifiers.new('Reference','ARMATURE').object=rig
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type!='VIEW_3D':continue
            view=area.spaces.active
            view.region_3d.view_location=(0,0,.91)
            view.region_3d.view_distance=3.46
            view.region_3d.view_rotation=Quaternion((0,0,1),pi-.24)@Quaternion((1,0,0),1.49)
            view.shading.type='MATERIAL'
            view.overlay.show_overlays=False
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/(name.title()+'.blend')),compress=True)

if __name__=='__main__':
    import argparse
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('donor',type=Path)
    cli.add_argument('--only',choices=['finch','rowan'])
    args=cli.parse_args()
    for person in ([args.only] if args.only else ['finch','rowan']):
        create(person,args.donor)
