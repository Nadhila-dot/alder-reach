"""Blender 4.5. Run from the project root. All origins are gameplay pivots."""
import bpy as b, math, random
from mathutils import Vector
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
r=random.Random(47)
def paint(name,hex,metal=0,rough=.64):
    m=b.data.materials.new(name)
    m.diffuse_color=tuple((c/255)**2.2 for c in bytes.fromhex(hex))+(1,)
    m.metallic=metal
    m.roughness=rough
    return m
wood=paint('Oak','a78052')
pine=paint('Pine','856141')
rail=paint('Enamel','365052',.31)
iron=paint('Iron','353535',.6)
brass=paint('Latch','bc9050',.68,.34)
felt=paint('Felt','271f1c')
gold=paint('Gilt','e9b758',.73,.23)
blue=paint('Glass','218584',.45,.17)
cream=paint('Ivory','e3d3a8')
red=paint('Carmine','9b3823')
leather=paint('Leather','492f26')
wool=paint('Oilskin','384742')
rubber=paint('Rubber','211e1d')
pieces=[]
def part(m,p,size,rot=(0,0,0),edge=0):
    o=b.context.object
    o.location=p
    o.dimensions=size
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=rot
    o.data.materials.append(m)
    if edge:
        bevel=o.modifiers.new('Wear','BEVEL')
        bevel.width=edge
        bevel.segments=3
        b.ops.object.modifier_apply(modifier=bevel.name)
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
        b.ops.object.modifier_apply(modifier='Normals')
    pieces.append(o)
def box(m,p,s,e=.005,a=(0,0,0)):
    b.ops.mesh.primitive_cube_add()
    part(m,p,s,a,e)
def orb(m,p,s,a=(0,0,0)):
    b.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10)
    b.ops.object.shade_smooth()
    part(m,p,s,a)
def rod(m,a,c,d):
    u,v=Vector(a),Vector(c)
    b.ops.mesh.primitive_cylinder_add(vertices=12)
    part(m,(u+v)/2,(d,d,(u-v).length),(v-u).to_track_quat('Z','Y').to_euler(),d*.1)
def hoop(m,p,r,d,a=(0,0,0)):
    b.ops.mesh.primitive_torus_add(major_segments=36,minor_segments=8,major_radius=r,minor_radius=d,location=p,rotation=a)
    o=b.context.object
    o.data.materials.append(m)
    pieces.append(o)
def finish(name):
    b.ops.object.select_all(action='DESELECT')
    for o in pieces:o.select_set(True)
    b.context.view_layer.objects.active=pieces[0]
    b.ops.object.join()
    o=b.context.object
    o.name=name
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    pieces.clear()
X=math.pi/2
box(rail,(0,0,.053),(1.09,.67,.106),.018)
box(felt,(0,0,.336),(.995,.56,.05))
for s in [-1,1]:
    for i in range(3):
        box([wood,pine,wood][i],(0,s*.302,.146+i*.129),(1.024,.052,.127))
        box(pine,(s*.513,0,.146+i*.129),(.044,.56,.127))
    box(rail,(0,s*.314,.459),(1.07,.053,.05))
    box(rail,(s*.513,0,.459),(.053,.6,.05))
    for t in [-1,1]:
        box(rail,(s*.494,t*.309,.27),(.109,.079,.43),.012)
        box(iron,(s*.323,t*.333,.266),(.061,.023,.429))
        for x in [.323,.493]:
            for z in [.105,.425]:orb(brass,(s*x,t*.349,z),(.018,.012,.018))
        box(iron,(s*.55,t*.109,.312),(.036,.063,.087))
        rod(brass,(s*.57,t*.11,.32),(s*.584,t*.087,.223),.016)
    rod(leather,(s*.584,-.093,.223),(s*.584,.093,.223),.031)
    box(brass,(s*.323,-.356,.405),(.083,.029,.12),.008)
    box(iron,(s*.323,-.375,.404),(.037,.012,.065))
    rod(brass,(s*.323-.046,-.382,.424),(s*.323+.046,-.382,.424),.019)
box(rail,(0,-.338,.27),(.387,.024,.189),.013)
for w,h in [(.121,.034),(.034,.127)]:box(cream,(-.103,-.352,.27),(w,.006,h),.001)
for i in range(11):
    box(cream,(.006+i*.013,-.352,.275),(r.uniform(.003,.011),.004,.071),0)
for i in range(42):
    box(pine,(r.uniform(-.27,.27),-.329,r.uniform(.11,.43)),(r.uniform(.02,.15),.002,.002),0)
finish('Case')
# Origin on the rear hinge.
box(rail,(0,-.32,.052),(1.1,.694,.113),.018)
for i in range(5):box(wood if i%2 else pine,(0,-.078-i*.122,.111),(1.015,.12,.021),.004)
for s in [-1,1]:
    box(iron,(s*.323,-.32,.119),(.067,.688,.02))
    box(brass,(s*.323,-.673,.064),(.082,.022,.104))
    for y in [-.622,-.054]:orb(brass,(s*.323,y,.132),(.024,.024,.013))
    rod(iron,(s*.32-.076,0,0),(s*.32+.076,0,0),.049)
for w,h in [(.238,.06),(.06,.238)]:box(cream,(0,-.32,.124),(w,h,.005),.001)
box(felt,(0,-.32,-.004),(.953,.55,.02))
finish('Lid')
for i in range(3):
    hoop(gold,(0,0,0),.082,.009)
    hoop(brass,(0,0,0),.063,.004)
    hoop(gold,(0,.096,0),.017,.004)
    for j in range(8):
        a=j*math.pi/4
        orb(gold,(.071*math.sin(a),.071*math.cos(a),0),(.011,.022,.009),(0,0,-a))
    for j in range(4+i):
        a=j*math.pi/(4+i)
        box(brass,(0,0,0),(.009,.13,.009),.002,(0,0,a))
    orb([blue,red,cream][i],(0,0,0),(.064,.064,.045))
    hoop(gold,(0,0,.015),.032,.004)
    finish(['Tide','Ember','Pearl'][i])
box(red,(0,0,0),(.184,.123,.062),.013)
box(cream,(0,0,.006),(.075,.125,.055),.005)
finish('Ration')
# Sealed display props, no combat or use mechanics.
box(leather,(0,.041,0),(.052,.25,.026),.013)
box(rubber,(0,-.112,0),(.041,.095,.034),.012)
for y in [-.15,-.08,.12]:box(brass,(0,y,0),(.055,.012,.037))
finish('Shiv')
for s in [-1,1]:
    pts=[(.09*math.cos(i*.32),s*i*.079,0) for i in range(8)]
    for a,c in zip(pts,pts[1:]):rod(pine,a,c,.024)
    box(leather,(.089,s*.034,0),(.032,.09,.036))
rod(cream,pts[-1],(pts[-1][0],-.553,0),.002)
finish('Bow')
# Local +Y points to the fingertips. Palm down. Cuff overlaps the sleeve.
orb(wool,(0,-.249,0),(.124,.474,.121))
for i in range(4):orb(wool,(0,-.049-i*.024,0),(.119+i*.004,.051,.106),(0,.02,.06*i))
box(leather,(0,-.015,0),(.113,.055,.092),.022)
box(brass,(.012,-.016,.046),(.041,.029,.008),.003)
box(rubber,(.012,-.016,.05),(.031,.019,.004),.002)
orb(leather,(0,.049,0),(.108,.146,.062))
box(leather,(0,.058,.007),(.097,.098,.05),.022)
for i in range(4):
    x=(i-1.5)*.022
    orb(rubber,(x,.087,.023),(.021,.033,.016))
    rod(pine,(x,.024,.031),(x,.066,.034),.0016)
orb(leather,(-.047,.05,-.009),(.04,.082,.038),(.1,.1,.66))
orb(leather,(-.068,.086,-.017),(.03,.057,.031),(-.32,0,.24))
finish('Glove')
orb(leather,(0,.018,0),(.024,.052,.025))
orb(rubber,(0,.035,.006),(.023,.02,.017))
finish('Digit')
orb(leather,(0,.017,0),(.022,.05,.022))
orb(rubber,(0,.025,-.003),(.022,.03,.02))
finish('Tip')
out=Path('assets/mercy/landfall.glb').resolve()
b.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_texcoords=False,export_animations=False)
