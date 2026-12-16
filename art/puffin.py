"""Bellwether colliery No. 7, an original three-foot-gauge 0-6-0T.
Blender metres. +Y is the smokebox end. All moving parts export at their pivots.
"""
import bpy as b, math, random
from pathlib import Path
from mathutils import Vector
from math import cos, sin, pi, tau
b.ops.wm.read_factory_settings(use_empty=True)
def mat(name,hex,metal=.35,rough=.43):
    m=b.data.materials.new(name)
    m.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(hex))+(1,)
    m.metallic=metal
    m.roughness=rough
    return m
black=mat('Graphite','272c30',.55)
iron=mat('Cast','454848',.63)
green=mat('Brunswick','12554a',.43)
light=mat('Lining','a1c28a')
rim=mat('Chrome','b6b3a9',.72,.28)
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
# Underframe, running boards, red buffer beams and screw couplings
box(black,(0,0,.65),(.75,5.7,.39),.03)
box(iron,(0,0,.897),(2.04,5.94,.102),.025)
for s in (-1,1):
    box(red,(0,s*2.93,.71),(2.09,.16,.36),.024)
    box(black,(0,s*3.05,.69),(.26,.18,.19))
    ring(iron,(0,s*3.17,.6),.105,.023,(0,X,0))
    for t in [-1,1]:
        rod(iron,(t*.69,s*3,.71),(t*.69,s*3.22,.71),.099)
        dial(black,t*.69,s*3.23,.71,.174,.053)
        for i in range(4):dial(brass,t*(.28+i*.09),s*3.016,.72,.018,.021)
    box(red,(s*.995,0,.9),(.038,5.81,.044))
    for j in range(3):
        box(iron,(s*1.035,-1.95,.33+j*.192),(.244,.64,.045))
    for y in [-2.19,-1.7]:
        box(black,(s*.935,y,.606),(.053,.065,.57))
    for y in [-1.13,0,1.13]:
        box(black,(s*.425,y,.72),(.07,.46,.25))
    rod(black,(s*.76,1.83,.53),(s*.76,2.46,.53),.195,32)
    for y in [1.845,2.427]:dial(brass,s*.76,y,.53,.206,.037)
    dial(iron,s*.76,2.48,.53,.165)
    bolts(s*.76,2.505,.53,.128,10,.017,black)
# Boiler, smokebox, radial door dogs, number plate and chimney
rod(green,(0,-1.23,1.65),(0,1.59,1.65),.606,64)
rod(black,(0,1.58,1.65),(0,2.53,1.65),.629,64)
for y in [-.86,-.2,.48,1.28,1.59,2.44]:
    ring(brass if y<2 else iron,(0,y,1.65),.612 if y<1.59 else .636,.022)
dial(iron,0,2.55,1.65,.593,.064)
dial(black,0,2.592,1.65,.511,.061)
ring(brass,(0,2.627,1.65),.498,.018)
bolts(0,2.59,1.65,.562,28,.014,black)
for i in range(10):
    a=tau*i/10
    box(iron,(.478*cos(a),2.65,1.65+.478*sin(a)),(.159,.049,.044),.009,(0,-a,0))
dial(brass,0,2.646,1.65,.166)
dial(red,0,2.667,1.65,.149)
for y,r,h in [(-.52,.239,2.65),(.83,.184,2.55)]:
    upright(brass,0,y,2.18,2.28,r+.06,r)
    upright(green,0,y,2.28,h,r)
    upright(brass,0,y,h,h+.061,r+.018,r*.75)
    upright(brass,0,y,h+.061,h+.085,r*.75,.03)
for z,h,r,R,m in [(2.21,2.34,.32,.19,iron),(2.34,3.02,.19,.234,black),(3.02,3.13,.233,.296,copper),(3.13,3.2,.307,.307,brass),(3.2,3.21,.26,.26,coal)]:
    upright(m,0,2,z,h,r,R)
box(black,(0,2.43,2.333),(.11,.12,.34))
dial(black,0,2.55,2.54,.186,.271)
dial(glass,0,2.699,2.54,.146,.015)
ring(brass,(0,2.707,2.54),.151,.023)
# Water tanks, double pinstripes and handrails
for s in [-1,1]:
    box(green,(s*.708,.227,1.373),(.415,2.65,.808),.043)
    for h in [1.053,1.696]:
        box(brass,(s*.917,.225,h),(.012,2.47,.016),.002)
        box(light,(s*.917,.225,h+(.027 if h<1.1 else -.027)),(.012,2.41,.006),0)
    for y in [-1.005,1.455]:
        box(brass,(s*.916,y,1.375),(.015,.017,.655))
    upright(black,s*.728,1.17,1.78,1.865,.141)
    upright(brass,s*.728,1.17,1.865,1.9,.153)
    tube(copper,.033,(s*.51,-1.1,2.041),(s*.51,1.53,2.041),(s*.543,1.67,1.957),(s*.73,1.79,1.17),(s*.73,2.07,.654))
    for y in [-.86,.27,1.35,2.29]:
        rod(brass,(s*.516,y,1.891),(s*.835,y,1.891),.018)
    rod(brass,(s*.828,-1.,1.89),(s*.828,2.36,1.89),.021)
    for i in range(16):
        y=-.94+i*.153
        rod(iron,(s*.913,y,1.012),(s*.93,y,1.012),.011,8)
# Cab and coal bunker
for s in [-1,1]:
    for y in [-1.09,-2.806]:
        box(green,(s*.976,y,2.05),(.095,.114,2.21))
    for y in [-1.54,-2.42]:upright(brass,s*1.05,y,1.02,2.23,.026)
    for y in [-1.32,-2.625]:
        box(green,(s*.975,y,1.47),(.1,.475,1.065))
    box(green,(s*.988,-1.951,3.00),(.105,1.83,.284))
    box(brass,(s*1.044,-1.951,2.88),(.014,1.78,.022))
    box(black,(s*1.036,-1.951,3.007),(.025,.597,.222))
    box(brass,(s*1.055,-1.951,3.007),(.012,.57,.198))
    box(red,(s*1.064,-1.951,3.007),(.012,.53,.171))
for i in range(-7,8):
    x=i*.157
    box(black,(x,-1.986,3.33-.145*x*x),(.168,2.19,.076),.009,(0,.28*x,0))
for y in [-1.08,-2.817]:
    box(green,(0,y,3.073),(1.96,.111,.206))
    box(green,(0,y,2.419),(.081,.1,1.195))
    box(green,(0,y,1.387),(1.96,.121,.86))
    box(brass,(0,y-.07,1.831),(1.96,.042,.036))
box(green,(0,-2.81,1.74),(1.95,.27,.41))
rng=random.Random(46)
for i in range(42):
    b.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=rng.uniform(.053,.104))
    add(coal,(rng.uniform(-.91,.91),rng.uniform(-2.89,-2.7),rng.uniform(1.924,1.97)))
for i in range(12):box(wood,((i-5.5)*.153,-1.95,.963),(.15,1.65,.046))
finish('Engine')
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
# Animated driving wheels and crank pins
for s in [-1,1]:
    x=s*.49
    rod(iron,(x-.07,0,0),(x+.07,0,0),.139,32)
    for i in range(14):
        a=tau*i/14
        rod(red,(x,0,0),(x,.414*cos(a),.414*sin(a)),.031,8)
    ring(red,(x,0,0),.388,.047,(0,X,0))
    ring(rim,(x,0,0),.427,.043,(0,X,0))
    ring(iron,(x-s*.053,0,0),.452,.025,(0,X,0))
    rod(brass,(x,0,.213),(s*.655,0,.213),.067,20)
    box(iron,(x,0,-.24),(.112,.433,.106),.035)
rod(iron,(-.56,0,0),(.56,0,0),.069)
finish('Drivers')
out=Path('assets/rail/puffin.glb').resolve()
b.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_animations=False)
