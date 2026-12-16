"""Adapt yanix's Locomotive (CC BY 4.0, see CREDITS.md) for Bellwether.
Supply the original downloaded locomotive.glb as argv[1]. All parts export
in metres with +Y toward the front. Godot drives the pivots and instrument panel.
"""
import bpy as b, random, sys
from pathlib import Path
from mathutils import Vector, Matrix
from math import cos, sin, pi, tau
b.ops.wm.read_factory_settings(use_empty=True)
source=Path(sys.argv[1]) if len(sys.argv)>1 else Path.home()/'Downloads/locomotive.glb'
b.ops.import_scene.gltf(filepath=str(source))
# Align the main crank axle to the path origin. Re-centre the tender separately.
pieces={1:'Engine',0:'MainR',22:'MainL',2:'BarR',21:'BarL',4:'SlideR',20:'SlideL'}
for obj in list(b.context.scene.objects):
    if obj.type!='MESH':continue
    idx=int(obj.name.split('.')[1].split('_')[0]) if '.' in obj.name else -1
    tender=idx==-1 or idx in (3,7,8,9,10,11,12,13)
    transform=Matrix.Translation((0,4.43 if tender else -2,0)) @ Matrix.Rotation(pi/2,4,'Z') @ obj.matrix_world
    obj.parent=None
    obj.matrix_world=Matrix.Identity(4)
    obj.data.transform(transform)
    if idx==1:
        # Enlarge the spectacle opening above the pressure gauges.
        for v in obj.data.vertices:
            x,y,z=v.co
            if -2.01<y<-1.77 and abs(x)<.95:
                if abs(z-2.712)<.01:v.co.z=2.36
                if abs(z-2.681)<.01:v.co.z=2.32
                if abs(z-2.878)<.01:v.co.z=3.015
                if abs(z-2.91)<.01:v.co.z=3.047
                if abs(abs(x)-.714)<.01:v.co.x=x*1.15
                if abs(abs(x)-.785)<.01:v.co.x=x*1.108
    if idx==-1:obj.name='Tender'
    elif idx in pieces:obj.name=pieces[idx]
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
    obj.data.materials[0].name='Wagon' if idx==-1 else 'SmokedSteel'
for obj in list(b.context.scene.objects):
    if obj.type=='EMPTY':b.data.objects.remove(obj,do_unlink=True)
def mat(name,hex,metal=.35,rough=.43):
    m=b.data.materials.new(name)
    m.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(hex))+(1,)
    m.metallic=metal
    m.roughness=rough
    return m
black=mat('Graphite','272c30',.55)
iron=mat('Cast','454848',.63)
red=mat('Vermilion','ac3123')
brass=mat('Brass','e3af56',.68,.28)
copper=mat('Copper','c07543',.66)
wood=mat('Oak','885330',0)
hot=mat('Flame','ff902c',0)
glass=mat('Lens','ffe4a4',0)
coal=mat('Coal','19191d',.21,.7)
ivory=mat('Porcelain','f7edcf',.04)
parts=[]
X=pi/2
def add(m,p):
    o=b.context.object
    o.location=p
    o.data.materials.append(m)
    parts.append(o)
    return o
def box(m,p,size,e=.008,a=(0,0,0)):
    b.ops.mesh.primitive_cube_add()
    o=add(m,p)
    o.dimensions=size
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=a
    if e:
        mod=o.modifiers.new('Fillet','BEVEL')
        mod.width=e
        mod.segments=2
        b.ops.object.modifier_apply(modifier=mod.name)
        mod=o.modifiers.new('Normals','WEIGHTED_NORMAL')
        b.ops.object.modifier_apply(modifier=mod.name)
def rod(m,p,q,r,n=16,r2=None):
    v=Vector(q)-Vector(p)
    b.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=v.length)
    o=add(m,Vector(p)+v*.5)
    o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
    for f in o.data.polygons:f.use_smooth=len(f.vertices)==4
def ring(m,p,r,w,rot=(X,0,0),n=40):
    b.ops.mesh.primitive_torus_add(major_segments=n,minor_segments=8,major_radius=r,minor_radius=w,rotation=rot)
    add(m,p)
    b.ops.object.shade_smooth()
def tube(m,r,*pts):
    for u,v in zip(pts,pts[1:]):rod(m,u,v,r,10)
def finish(name):
    b.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    b.context.view_layer.objects.active=parts[0]
    b.ops.object.join()
    o=b.context.object
    o.name=name
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    parts.clear()
def dial(m,x,y,h,r,d=.04):
    rod(m,(x,y-d/2,h),(x,y+d/2,h),r,48)
def bolts(x,y,h,r,count=12,s=.011,m=brass):
    for i in range(count):
        a=tau*i/count
        u,v=x+r*cos(a),h+r*sin(a)
        rod(m,(u,y-.008,v),(u,y+.008,v),s,6)
def upright(m,x,y,z,h,r,R=None):
    rod(m,(x,y,z),(x,y,h),r,40,R)

# Weathered smokebox face, dogs, hinges, number plate and headlight reflector.
dial(black,0,3.292,1.96,.565,.082)
ring(iron,(0,3.342,1.96),.533,.027)
bolts(0,3.355,1.96,.529,26,.017,iron)
dial(iron,0,3.346,1.96,.444,.056)
dial(black,0,3.381,1.96,.405,.027)
ring(brass,(0,3.401,1.96),.393,.009)
for i in range(8):
    a=(i+.5)*tau/8
    box(iron,(.451*cos(a),3.413,1.96+.451*sin(a)),(.132,.046,.034),.005,(0,-a,0))
    dial(brass,.484*cos(a),3.44,1.96+.484*sin(a),.018)
for z in (1.824,2.096):
    box(iron,(-.29,3.416,z),(.349,.047,.042))
    upright(iron,-.44,3.435,z-.057,z+.057,.033)
dial(brass,0,3.434,1.96,.164)
dial(red,0,3.458,1.96,.143,.023)
dial(glass,0,3.328,2.92,.163,.029)
ring(brass,(0,3.35,2.92),.181,.022)
ring(brass,(0,2.5,4.08),.26,.012,(0,0,0))
# A suspended bell, safety valves, whistle pipes and copper air line.
box(black,(0,1.79,2.521),(.438,.176,.188))
for s in [-1,1]:
    upright(iron,s*.185,1.79,2.6,2.99,.034)
    tube(iron,.029,(s*.9,4.085,.844),(s*.9,3.975,1.27),(s*.77,3.395,1.413),(s*.76,3.06,1.407))
    tube(copper,.019,(s*.72,-1.89,1.577),(s*.79,-1.75,1.493),(s*.865,1.68,1.49),(s*.78,1.92,1.33),(s*.78,2.57,1.29))
    tube(brass,.019,(s*.667,-1.9,2.12),(s*.689,-1.77,2.15),(s*.689,2.72,2.15),(s*.594,3.072,2.01))
    for y in (-1.74,-.86,.05,.89,1.86,2.69):
        rod(iron,(s*.39,y,2.15),(s*.69,y,2.15),.021)
        dial(brass,s*.689,y,2.15,.03)
    for i in range(3):
        box(iron,(s*.958,-3.65,.57+i*.23),(.273,.503,.037))
    for y in [-3.43,-3.87]:
        upright(black,s*.902,y,.56,1.36,.03)
        upright(brass,s*.939,y,1.36,2.26,.021)
    z=2.78+s*.064
    upright(brass,s*.288,-.56,2.35,z,.058)
    upright(copper,s*.288,-.56,z,z+.062,.075)
for y in (-1.8,-.69,.28,1.02,2.22):
    ring(iron,(0,y,1.963),.583 if y<0 else .529,.018)
rod(iron,(-.24,1.79,2.95),(.24,1.79,2.95),.032)
upright(brass,0,1.79,2.689,2.77,.154,.101)
upright(brass,0,1.79,2.77,2.927,.101,.073)
ring(brass,(0,1.79,2.69),.147,.012,(0,0,0))
upright(iron,0,1.79,2.65,2.78,.023)
for j in range(11):box(wood,((j-5)*.165,-3.079,1.392),(.161,1.986,.05))
finish('Fittings')
# Low polygon broken coal bed and tank filler in tender-local coordinates.
rng=random.Random(28)
box(coal,(0,.53,1.975),(1.55,2.12,.25),.041)
for i in range(104):
    x,y=rng.uniform(-.712,.712),rng.uniform(-.36,1.404)
    b.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=rng.uniform(.112,.21))
    o=add(coal,(x,y,2.113+.345*max(0,1-x*x-y*y*.42)))
    o.rotation_euler=(x,y,rng.random()*6)
upright(iron,0,-1.55,1.69,2.241,.327)
upright(black,0,-1.55,2.24,2.31,.371)
box(brass,(0,-1.55,2.328),(.213,.038,.05))
finish('Load')
# Cab backhead
box(black,(0,-1.195,1.431),(1.25,.24,.94),.048)
dial(iron,0,-1.28,1.641,.596,.124)
dial(black,0,-1.35,1.641,.55,.04)
ring(copper,(0,-1.376,1.641),.535,.021)
bolts(0,-1.347,1.641,.566,34,.012)
for s in [-1,1]:
    for i in range(3):
        x=s*(.657+i*.077)
        tube(copper,.021,(x,-1.29,1.),(x,-1.29,1.87-i*.092),(x-s*.09,-1.334,2.-i*.092),(s*.413,-1.34,2.-i*.092))
        for z in [1.23,1.58-i*.067]:
            upright(brass,x,-1.29,z,z+.066,.036)
    for x,z in [(s*.704,1.62),(s*.413,1.515)]:
        dial(brass,x,-1.42,z,.048,.24)
        ring(red,(x,-1.57,z),.092,.014)
        for a in range(3):rod(red,(x,-1.57,z),(x+.088*cos(a*tau/3),-1.57,z+.088*sin(a*tau/3)),.008)
        dial(brass,x,-1.59,z,.023)
for x,z,r in [(-.344,2.088,.147),(0,2.178,.18),(.344,2.088,.147)]:
    dial(black,x,-1.422,z,r+.024,.132)
    dial(ivory,x,-1.492,z,r,.012)
    ring(brass,(x,-1.505,z),r+.006,.013)
    rod(copper,(x,-1.39,z),(x,-1.39,z-.45),.016)
for x in [-.564,-.474]:upright(brass,x,-1.487,1.566,1.913,.009)
for z in [1.55,1.914]:upright(brass,-.519,-1.487,z,z+.035,.045)
box(iron,(0,-1.395,1.285),(.62,.136,.407),.044)
box(coal,(0,-1.469,1.285),(.522,.032,.327),.025)
box(hot,(0,-1.492,1.285),(.461,.013,.237),.015)
for i in range(-6,7):box(iron,(i*.038,-1.505,1.28),(.014,.015,.257))
for z in [1.198,1.35]:box(black,(0,-1.52,z),(.481,.023,.023))
finish('Backhead')
out=Path('assets/rail/puffin.glb').resolve()
b.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_animations=False)
