"""Bellwether No. 28 cab, independently authored in Blender metres.
Coordinates below are right, up, aft. Each moving assembly has a local pivot.
Run with bpy 4.5 from the project root.
"""
from math import sin, cos, pi, tau, radians
from pathlib import Path
from random import Random
import bpy
import bmesh
import numpy as np
from mathutils import Vector as V

bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path('assets/rail').resolve()
rng=Random(712)
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
# Tints, expressed as sRGB. Runtime material adds tarnish and rubbed edges.
palette={'Steel':'393e41','Gunmetal':'232627','Nickel':'989892','Brass':'ae783b',
         'Copper':'965432','Red':'97231b','Ebony':'2e1b12','Oak':'72452b',
         'Jacket':'2b3134','Graphite':'393b3c','Livery':'202b2f','Lamp':'ffbc63','Hearth':'f85d12','Coal':'181517','Water':'68918b','Ivory':'e8dbbb'}
materials={}
for name,hexcode in palette.items():
    m=bpy.data.materials.new(name)
    m.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(hexcode))+(1,)
    materials[name]=m
verts,faces,attrs,polish=[],[],[],[]
def vertex(p,wear=0.):
    x,y,z=p
    verts.append((x,-z,y))
    polish.append(wear)
    return len(verts)-1
def face(m,idx,smooth=True):
    faces.append(idx)
    attrs.append((m,smooth))
def finish(name,pivot=(0,0,0)):
    x,y,z=pivot
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([(a-x,b+z,c-y) for a,b,c in verts],[],faces)
    slots=list(dict.fromkeys(m for m,_ in attrs))
    for key in slots:mesh.materials.append(materials[key])
    for poly,(mat,smooth) in zip(mesh.polygons,attrs):
        poly.material_index=slots.index(mat)
        poly.use_smooth=smooth
    wear=mesh.color_attributes.new(name='Wear',type='FLOAT_COLOR',domain='POINT')
    for v,a in zip(wear.data,polish):v.color=(a,a,a,1)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=(x,-z,y)
    verts.clear();faces.clear();attrs.clear();polish.clear()

def join(m,a,b,smooth=True):
    for i in range(len(a)):
        face(m,[a[i-1],a[i],b[i],b[i-1]],smooth)
def basis(axis):
    w=V(axis).normalized()
    u=w.cross(Y if abs(w.y)<.9 else Z).normalized()
    return u,w.cross(u),w
def turn(m,base,axis,profile,n=20,closed=False):
    u,v,w=basis(axis)
    rings=[]
    for d,r,*wear in profile:
        org=V(base)+w*d
        rings.append([vertex(org+(u*cos(tau*i/n)+v*sin(tau*i/n))*r,wear[0] if wear else .08) for i in range(n)])
    for a,b in zip(rings,rings[1:]):join(m,a,b,n>8)
    if closed:join(m,rings[-1],rings[0])
    else:
        face(m,rings[0],False)
        face(m,rings[-1],False)
def rod(m,a,b,r,n=12,r2=None):
    delta=V(b)-V(a)
    turn(m,a,delta,[(0,r),(delta.length,r if r2 is None else r2)],n)
def disc(m,x,y,z,r,thick=.012,n=24):
    rod(m,(x,y,z-thick),(x,y,z),r,n)
def ring(m,p,axis,r,s,n=32,k=8):
    turn(m,p,axis,[(s*sin(tau*j/k),r+s*cos(tau*j/k),.2+.35*max(0,sin(tau*j/k))) for j in range(k)],n,True)
def bolt(x,y,z,r=.009,m='Nickel'):
    disc('Gunmetal',x,y,z+.002,r*1.38,.006,12)
    turn(m,(x,y,z),Z,[(0,r),(.008,r,.45),(.01,.77*r,.8)],6)

def panel(m,p,w,h,d,r=.009,e=.002):
    # Rounded corners and an inset bevel along the machined face.
    x,y,z=p
    rings=[]
    for dz,shrink,wear in [(-d,0,.04),(-e,0,.34),(-.25*e,e*.34,.8),(0,e,.2)]:
        loop=[]
        for j in range(4):
            for k in range(5):
                a=pi*.5*(j+k*.25)
                loop.append(vertex((x+(1 if j in (0,3) else -1)*(w*.5-r)+(r-shrink)*cos(a),
                                    y+(1 if j<2 else -1)*(h*.5-r)+(r-shrink)*sin(a),z+dz),wear))
        rings.append(loop)
    for a,b in zip(rings,rings[1:]):join(m,a,b)
    face(m,rings[0],False)
    face(m,rings[-1],False)
def pipe(m,r,*points):
    # Sweep through rounded elbows, including runs that turn out of plane.
    pts=list(map(V,points))
    path=[pts[0]]
    for a,b,c in zip(pts,pts[1:],pts[2:]):
        d=min(.064,(b-a).length*.43,(c-b).length*.43)
        start=b+(a-b).normalized()*d
        end=b+(c-b).normalized()*d
        for j in range(6):
            t=j/5
            path.append(start*(1-t)**2+2*t*(1-t)*b+t*t*end)
    path.append(pts[-1])
    rings=[]
    u=basis(path[1]-path[0])[0]
    for i,p in enumerate(path):
        w=(path[min(i+1,len(path)-1)]-path[max(0,i-1)]).normalized()
        v=w.cross(u).normalized()
        u=v.cross(w)
        rings.append([vertex(p+r*(u*cos(j*tau/12)+v*sin(j*tau/12))) for j in range(12)])
    for a,b in zip(rings,rings[1:]):join(m,a,b)
    face(m,rings[0],False)
    face(m,rings[-1],False)
def union(p,axis=Y,r=.016):
    p=V(p)
    turn('Brass',p,axis,[(-.041,r),(-.038,1.3*r),(-.029,1.3*r,.62),(-.028,r),(.029,r),(.03,1.28*r,.54),(.04,1.28*r)],16)
    turn('Brass',p,axis,[(-.023,1.52*r),(-.02,1.71*r,.65),(.017,1.71*r,.65),(.022,1.55*r)],6)
    ring('Gunmetal',p+axis*.024,axis,r*1.1,.002,14,5)

def handwheel(p,r,n=5):
    p=V(p)
    ring('Red',p,Z,r,r*.105,40,10)
    turn('Red',p,Z,[(-.033,r*.17),(-.01,r*.246),(.009,r*.219,.47),(.012,r*.17)],20)
    for i in range(n):
        a=i*tau/n+.16
        axis=X*cos(a)+Y*sin(a)
        rod('Red',p+axis*r*.16-Z*.013,p+axis*r,r*.108,10,r*.064)
    turn('Brass',p,Z,[(.01,r*.135),(.021,r*.135,.6),(.024,r*.11)],6)
    rod('Steel',p+Z*.024,p+Z*.029,r*.062,12)
def valve(x,y,z,r):
    p=V((x,y,z))
    disc('Steel',x,y,z-.093,.036,.132)
    turn('Brass',p,Z,[(-.125,.027),(-.106,.036),(-.082,.035,.63),(-.069,.024),(-.052,.023)],16)
    turn('Nickel',p,Z,[(-.067,.026),(-.049,.026,.51),(-.045,.019)],6)
    rod('Steel',p-Z*.047,p,.011)
    handwheel(p,r,4 if r<.065 else 5)

# Boiler, smokebox and side tanks. Dimensions in world metres, independent
# of the imported running gear and the cab fittings.
height=1.542
front=-2.373
def sideplate(m,s,x,y,z,w,h,d,r=.012,e=.003):
    # Orient the beveled face along the outward normal.
    begin=len(verts)
    panel(m,(0,0,0),w,h,d,r,e)
    for i in range(begin,len(verts)):
        a,b,c=verts[i]
        verts[i]=(s*(x-b),-z+a*s,y+c)
def rivet(p,axis,r=.012,m='Steel'):
    turn(m,p,axis,[(-.003,r),(.003,r,.17),(.009,r*.71,.47),(.011,r*.29,.28)],8)
def forward_plate(m,p,r,t,n=40):
    turn(m,p,-Z,[(0,r),(.77*t,r,.25),(t,r*.971,.43)],n)
# Tapered lagging with sectional straps. Cast front and dished smokebox door.
turn('Jacket',(0,height,0),Z,[(-2.32,.624),(-2.27,.643),(-1.31,.643),(-1.288,.631),
    (-.78,.631),(-.397,.67),(.912,.67),(1.31,.699),(1.42,.69)],64)
for z,r in [(-2.266,.643),(-1.38,.643),(-.836,.631),(-.396,.671),(.188,.671),(.823,.671),(1.245,.696)]:
    turn('Steel',(0,height,z),Z,[(-.021,r),(-.016,r+.013,.32),(.016,r+.013,.32),(.021,r)],64,True)
turn('Graphite',(0,height,front),Z,[(0,.583),(.009,.624,.36),(.027,.652),(.089,.654),(.113,.622)],64)
for j in range(32):
    a=j*tau/32
    rivet((.604*cos(a),height+.604*sin(a),front+.004),-Z,.014)
ring('Nickel',(0,height,front+.005),Z,.634,.0065,64)
forward_plate('Steel',(0,height,front),.519,.037,64)
turn('Graphite',(0,height,front-.028),-Z,[(0,.479),(.02,.468,.25),(.044,.42),(.066,.333),(.077,.12)],64)
ring('Gunmetal',(0,height,front-.052),Z,.446,.014,64)
for j in range(12):
    a=(j+.5)*tau/12
    v=X*cos(a)+Y*sin(a)
    p=V((0,height,front-.055))+v*.505
    rod('Steel',p-v*.058,p+v*.058,.022,8)
    turn('Steel',p,-Z,[(-.061,.023),(.027,.022),(.03,.015,.43)],6)
    rivet(p-Z*.029,-Z,.011,'Nickel')
for y in (height-.173,height+.173):
    panel('Steel',(-.316,y,front-.031),.347,.047,.047)
    rod('Steel',(-.478,y-.059,front-.064),(-.478,y+.059,front-.064),.032,16)
# A cast lamp socket on the axis of the smokebox door. Keep the cast
# number disc above the reflector so it stays legible from track level.
number=V((0,height+.334,front-.052))
forward_plate('Brass',number,.107,.034)
forward_plate('Red',number-Z*.034,.098,.012)
ring('Brass',number-Z*.048,Z,.089,.003)
p=V((0,height,front-.09))
turn('Gunmetal',p,-Z,[(0,.209),(.02,.219),(.032,.216,.49),(.039,.174),
     (.111,.189),(.126,.201),(.157,.201),(.164,.174)],56)
ring('Nickel',p-Z*.042,Z,.175,.005,56)
turn('Brass',p,-Z,[(.118,.201),(.122,.208,.6),(.154,.208),(.166,.202,.75),
     (.17,.18,.32),(.165,.173),(.119,.172)],56,True)
ring('Gunmetal',p-Z*.164,Z,.171,.006,56)
for i in range(10):
    a=tau*i/10
    rivet(p+(X*cos(a)+Y*sin(a))*.191-Z*.166,-Z,.007,'Nickel')
turn('Lamp',p,-Z,[(.154,.166),(.167,.165),(.184,.137),(.196,.085),(.201,.032)],56)
for r,d in [(.054,.2),(.089,.195),(.122,.188),(.149,.177)]:
    ring('Ivory',p-Z*d,Z,r,.0023,48,6)
pipe('Copper',.009,p+X*.18-Z*.075,p+X*.279-Z*.075,p+X*.362-Y*.098-Z*.039,p+X*.376-Y*.187+Z*.033)
# Broad, low stack with a hollow mouth, flared top and a continuous saddle.
turn('Graphite',(0,2.089,-1.846),Y,[(0,.29),(.105,.28),(.142,.247,.33),(.17,.192),
    (.207,.165),(.551,.189),(.595,.22),(.66,.223),(.678,.215,.4),(.68,.167),(.635,.156),(.04,.146)],48,True)
rod('Gunmetal',(0,2.132,-1.846),(0,2.195,-1.846),.151,32)
ring('Steel',(0,2.725,-1.846),Y,.22,.009,48)
for z,r,h in [(-.858,.215,.234),(.509,.284,.296)]:
    turn('Jacket',(0,2.113,z),Y,[(0,r+.071),(.103,r+.056),(.121,r+.02),(.163,r),(h,r),
          (h+.026,r*.97),(h+.059,r*.81),(h+.08,r*.43),(h+.086,.026)],40)
    ring('Steel',(0,2.113+h,z),Y,r,.009)
for s in (-1,1):
    turn('Brass',(s*.174,2.159,1.058),Y,[(0,.053),(.093,.051),(.102,.034),(.217,.034),(.227,.046),(.253,.043)],16)
    # Continuous running boards and a water tank on each flank.
    sideplate('Gunmetal',s,.834,1.008,-.485,3.739,.097,.431,.026,.008)
    sideplate('Nickel',s,.839,1.033,-.487,3.696,.016,.018,.006,.002)
    sideplate('Jacket',s,.781,1.356,.162,2.424,.618,.339,.089,.014)
    for j in range(3):
        z=-.634+j*.796
        sideplate('Steel',s,.788,1.357,z,.765,.533,.024,.054,.006)
        sideplate('Livery',s,.796,1.357,z,.736,.501,.016,.045,.004)
        for edge in [-1,1]:
            for i in range(6):rivet((s*.796,1.357+edge*.217,z+(i-2.5)*.121),X*s,.009)
            for i in range(3):rivet((s*.796,1.357+(i-1)*.108,z+edge*.319),X*s,.01)
        if j==1:
            sideplate('Brass',s,.81,1.362,z,.619,.149,.026,.049)
            sideplate('Gunmetal',s,.814,1.362,z,.603,.133,.018,.043)
        else:
            for i in range(4):
                sideplate('Gunmetal',s,.814,1.288+i*.048,z,.299,.026,.022,.012)
    # Footboard brackets, steam delivery, feed piping, sand line and handrails.
    for z in (-2.181,-1.646,-1.069,-.433,.17,.821,1.293):
        rod('Gunmetal',(s*.432,.761,z),(s*.813,.973,z),.03,8)
        rivet((s*.835,.986,z),X*s,.012)
        rod('Steel',(s*.436,1.86,z),(s*.704,1.86,z),.016,12)
        union((s*.698,1.86,z),Z,.015)
    pipe('Steel',.019,(s*.621,1.688,1.373),(s*.697,1.86,1.349),(s*.697,1.86,-2.288),(s*.48,1.84,-2.31))
    pipe('Copper',.016,(s*.603,1.683,1.397),(s*.661,1.713,1.103),(s*.661,1.713,-1.19),(s*.674,1.497,-1.283),(s*.391,1.492,-1.284))
    pipe('Steel',.067,(s*.506,1.629,-1.746),(s*.674,1.521,-1.746),(s*.719,1.142,-1.542),(s*.718,.52,-1.542))
    for h in (1.119,.914):union((s*.718,h,-1.542),Y,.069)
    for z in (-.54,.74):union((s*.661,1.713,z),Z,.016)
    pipe('Gunmetal',.031,(s*.55,1.398,-2.127),(s*.758,1.214,-2.413),(s*.773,.639,-2.664))
    # Short equalising reservoirs above the cylinders, forward steps and grab loops.
    turn('Graphite',(s*.654,1.203,-2.306),Z,[(0,.064),(.045,.126),(.09,.143),(.57,.143),(.63,.103),(.642,.037)],24)
    for z in (-2.188,-1.816):ring('Steel',(s*.654,1.203,z),Z,.144,.012)
    for j in range(3):panel('Steel',(s*.674,.463+j*.169,-2.43+j*.117),.277,.039,.153)
    pipe('Nickel',.015,(s*.793,.494,-2.616),(s*.793,1.024,-2.571),(s*.793,1.078,-2.278),(s*.793,1.004,-2.219))
panel('Gunmetal',(0,.651,-2.64),1.586,.186,.131,.027)
for j in (-1,1):
    for i in range(5):rivet((j*(.253+i*.106),.652,-2.772),-Z,.016)
panel('Steel',(0,.611,-2.732),.302,.219,.333,.049,.01)
ring('Steel',(0,.594,-3.056),Y,.091,.025)
# Steam header, washout plugs and a maker's plate on the rear of the boiler.
# This face is above the controls, in the sightline when tending the fire.
p=V((0,height,1.425))
ring('Steel',p,Z,.661,.022,64,8)
ring('Gunmetal',p,Z,.578,.009,64,6)
for j in range(21):
    a=(j+.5)*pi/21
    rivet(p+X*(.616*cos(a))+Y*(.616*sin(a)),Z,.014)
for s in (-1,1):
    pipe('Copper',.019,(s*.539,1.32,1.698),(s*.587,1.431,1.549),(s*.587,1.731,1.549),
         (s*.361,1.954,1.549),(s*.175,1.954,1.549),(s*.175,1.954,1.431))
    union((s*.267,1.954,1.549),X,.022)
    union((s*.587,1.618,1.549),Y,.017)
    turn('Brass',(s*.175,1.954,1.414),Z,[(0,.057),(.048,.057),(.05,.048)],8)
    for a in (.633,1.525):
        bolt(s*.511*cos(a),height+.511*sin(a),1.448,.029,'Steel')
    pipe('Steel',.018,(s*.079,1.439,1.499),(s*.079,1.755,1.499),(s*.204,1.755,1.499),(s*.204,1.755,1.42))
    union((s*.079,1.696,1.499),Y,.015)
panel('Brass',(0,1.873,1.452),.269,.081,.038,.036)
panel('Gunmetal',(0,1.873,1.458),.252,.07,.01,.034)
for s in (-1,1):bolt(s*.109,1.873,1.458,.006,'Brass')
finish('Boiler')

# Riveted backhead and cladding. Everything is attached to the barrel or manifold.
panel('Gunmetal',(0,1.827,2.281),1.08,.89,.264,.146,.014)
disc('Steel',0,1.99,2.278,.534,.277,64)
turn('Gunmetal',(0,1.99,2.27),Z,[(0,.523),(.024,.52),(.043,.502,.43),(.052,.483,.65),(.053,.468)],64)
ring('Steel',(0,1.99,2.324),Z,.467,.012,64)
for j in range(26):
    a=tau*j/26
    if sin(a)>-.6:bolt(.489*cos(a),1.99+.489*sin(a),2.307,.012,'Steel')
for s in [-1,1]:
    panel('Steel',(s*.44,1.723,2.337),.153,.545,.084,.04,.007)
    for i in range(8):bolt(s*.497,1.485+.067*i,2.338,.009,'Steel')
    # Varnished window posts, straps, screw heads and ceiling slats.
    panel('Oak',(s*.886,2.43,2.084),.087,1.242,.107,.012,.005)
    for y in (1.91,2.49,2.95):
        panel('Steel',(s*.886,y,2.096),.094,.049,.021)
        bolt(s*.886,y,2.096)
# Cast firehole rim, runners, stays and lower ashpan.
panel('Steel',(0,1.73,2.374),.698,.476,.128,.074,.013)
panel('Gunmetal',(0,1.74,2.403),.617,.372,.051,.05,.009)
for s in (-1,1):
    for i in range(5):bolt(s*.315,1.575+i*.079,2.373,.012)
    panel('Steel',(0,1.74+s*.173,2.479),.837,.03,.092,.008)
    for x in [-.38,-.22,0,.22,.38]:bolt(x,1.74+s*.173,2.48,.007)
panel('Gunmetal',(0,1.466,2.488),.772,.075,.306,.013,.006)
panel('Nickel',(0,1.481,2.49),.735,.014,.014,.004)
# Copper injector circuits, compression nuts, valve spindles and sight glass.
for s in (-1,1):
    for j in range(3):
        x=s*(.529+j*.103)
        z=2.411-j*.058
        y=2.284-j*.109+(0.067 if s<0 else 0)
        pipe('Copper' if j!=1 else 'Brass',.017-j*.002,(x,1.41,z+.16),(x,1.6,z),(x,y,z),(x-s*.174,y,z),(x-s*.24,y+.084,z-.18))
        for h in (1.66+j*.045,y-.068):union((x,h,z),Y,.019-j*.002)
    pipe('Steel',.019,(s*.483,1.497,2.258),(s*.804,1.497,2.258),(s*.804,2.293,2.258),(s*.677,2.463,2.167),(s*.375,2.463,2.092))
    union((s*.804,1.92,2.258),Y,.023)
    pipe('Copper',.012,(s*.1,2.1,2.313),(s*.1,2.356,2.412),(s*.29,2.356,2.412),(s*.29,2.281,2.293))
    union((s*.206,2.356,2.412),X,.013)
for args in [(-.735,2.13,2.446,.071),(-.621,1.889,2.5,.061),(-.466,1.62,2.51,.052),(.53,2.233,2.541,.057),(.723,2.096,2.428,.064),(.441,1.641,2.505,.058),(0,2.349,2.489,.078)]:
    if args[0]!=0:valve(*args)
finish('Injectors')
valve(0,2.349,2.489,.078)
# Separate the stem and wheel so the valve can open under boost.
finish('Manifold', (0,2.349,2.489))
for y in (1.926,2.227):
    disc('Brass',-.348,y,2.5,.038,.191)
    union((-.348,y,2.481),Z,.018)
    bolt(-.348,y,2.507,.011)
for x in [-.378,-.316]:rod('Nickel',(x,1.925,2.462),(x,2.219,2.462),.005)
rod('Gunmetal',(-.347,1.925,2.445),(-.347,2.219,2.445),.021,20)
for i in range(7):panel('Ivory',(-.369,1.956+i*.039,2.485),.014,.003,.003,.001,.0005)
# Pressure, water, speed and brake gauges, with turned double bezels.
for x,y,r in [(-.39,2.491,.117),(-.656,2.382,.076),(.371,2.472,.104),(.639,2.376,.073)]:
    pipe('Brass',.012,(x,2.15,2.291),(x,2.207,2.394),(x,y,2.394))
    union((x,y-r-.061,2.394),Y,.014)
    disc('Gunmetal',x,y,2.438,r+.022,.129,48)
    turn('Brass',(x,y,2.439),Z,[(-.04,r+.022),(-.026,r+.019),(-.007,r+.018,.5),(.005,r+.016,.65),(.006,r+.007,.77),(.003,r),(-.002,r)],48,True)
    ring('Nickel',(x,y,2.443),Z,r+.003,.002,48,6)
    disc('Ivory',x,y,2.437,r,.008,40)
# Graduated quadrant and spring detents behind the regulator.
for j in range(19):
    a=radians(22+j*7.5)
    x,y=.171*cos(a),2.071+.171*sin(a)
    disc('Steel',x,y,2.439,.019,.104,12)
    if j%2==0:disc('Brass',x,y,2.443,.005,.01,10)
disc('Steel',0,2.071,2.461,.086,.154,40)
ring('Brass',(0,2.071,2.458),Z,.068,.007)
for j in range(6):bolt(.073*cos(j*tau/6),2.071+.073*sin(j*tau/6),2.462,.007)
disc('Steel',.625,1.845,2.55,.067,.296,32)
union((.625,1.845,2.551),Z,.036)
finish('Backhead')
# Walk-in cab. Low iron steps, curved roof with timber lining and a rear coal gate.
# Keep the hot apron clear of the last driving axle. Behind its casting the
# oak boards sit directly on the solebars, leaving room under the low roof.
floor=1.410
joint=3.12
for j in range(-6,7):
    x=j*.151
    panel('Oak',(x,1.529,joint),.149,.05,joint-1.961,.006)
    panel('Oak',(x,floor-.025,4.635),.149,.05,4.635-joint,.006)
    for z,h in [(2.79,1.554),(3.175,floor),(4.49,floor)]:
        turn('Steel',(x,h-.003,z),Y,[(0,.009),(.005,.007)],8)
panel('Steel',(0,1.456,joint),1.969,.103,joint-1.949,.022)
panel('Steel',(0,floor-.064,4.644),1.969,.03,4.644-joint,.009)
panel('Gunmetal',(0,1.444,joint+.004),1.969,.17,.036,.01)
panel('Brass',(0,1.547,joint+.007),1.964,.015,.025,.004)
panel('Livery',(0,1.487,4.609),1.948,.154,.084)
for s in (-1,1):
    panel('Livery',(s*.97,1.49,3.606),.073,.155,3.606-joint)
    for z in (3.593,4.545):
        panel('Oak',(s*.963,1.46,z+.048),.086,.111,.096,.006)
panel('Gunmetal',(0,1.566,2.928),1.049,.024,.83)
for j in range(-9,10):panel('Steel',(j*.05,1.58,2.888),.012,.009,.385,.003,.001)
for s in (-1,1):
    # Side sheets and open entrances. Captive grab irons curve into the posts.
    for j in range(5):
        panel('Livery',(s*.97,1.63+j*.136,3.606),.073,.133,1.64)
    for z in (2.029,3.593,4.545):
        panel('Oak',(s*.963,2.485,z+.048),.086,1.97,.096,.013)
        for h in (1.672,2.206,3.372):
            panel('Gunmetal',(s*.962,h,z+.057),.1,.071,.115)
            bolt(s*.962,h,z+.058,.012,'Brass')
            rod('Brass',(s*1.006,h,z),(s*1.026,h,z),.011,8)
    panel('Oak',(s*.968,2.307,3.65),.135,.069,1.689)
    panel('Livery',(s*.989,3.443,3.612),.067,.205,1.677)
    for h in (1.61,2.233,3.394):
        panel('Brass',(s*1.009,h,3.605),.008,.019,1.635,.002,.001)
    for z in (3.607,4.49):
        pipe('Brass',.017,(s*.975,1.395,z),(s*1.072,1.395,z),(s*1.072,2.739,z),(s*.96,2.74,z))
        for h in (1.47,2.676):union((s*1.072,h,z),Y,.018)
        rod('Steel',(s*.93,.61,z),(s*.93,1.395,z),.023)
    for j in range(3):
        panel('Steel',(s*1.001,.622+j*.262,4.522),.269,.041,.969)
        for i in range(4):panel('Nickel',(s*(.913+i*.059),.645+j*.262,4.492),.013,.009,.912,.003,.001)
    # A small side lantern with protective wire cage.
    p=V((s*.849,3.141,3.568))
    rod('Steel',p+X*s*.12,p,.027)
    turn('Brass',p,Y,[(-.12,.039),(-.108,.077),(-.093,.084),(-.077,.064),(.074,.061),(.085,.086),(.097,.076),(.127,.049),(.182,.04)])
    turn('Lamp',p,Y,[(-.079,.055),(-.046,.065),(.043,.067),(.078,.054)])
    for j in range(7):
        a=j*tau/7
        q=p+(X*cos(a)+Z*sin(a))*.071
        rod('Steel',q-Y*.097,q+Y*.09,.004,6)
    ring('Steel',p,Y,.071,.004)
    panel('Livery',(s*.68,1.902,2.049),.594,.731,.078)
    panel('Oak',(s*.958,2.887,2.078),.085,1.255,.107)
    for i in range(7):bolt(s*(.48+i*.07),2.183,2.054,.009,'Brass')
# The curved valance is visible from both ends, with a rolled gutter on each side.
for j in range(-9,10):
    x=j*.118
    h=3.676-.142*x*x
    panel('Oak',(x,h,4.773),.118,.055,2.95,.006)
    panel('Gunmetal',(x,h+.042,4.79),.12,.053,2.99,.006)
    for z in (1.824,4.806):
        panel('Livery',(x,h-.041,z),.12,.136,.049,.005)
        bolt(x,h-.059,z,.01,'Brass')
for z in (1.801,4.8):
    pipe('Steel',.025,*[(j*.11,3.741-.142*(j*.11)**2,z) for j in range(-10,11)])
# Flush ceiling light with a brass retaining ring and wire guard.
p=V((0,3.648,2.64))
turn('Gunmetal',p,-Y,[(-.012,.156),(.014,.158),(.029,.135),(.042,.131)],40)
ring('Brass',p-Y*.038,Y,.133,.01,40)
turn('Lamp',p,-Y,[(.039,.124),(.064,.117),(.085,.086),(.098,.042),(.1,.016)],40)
for j in range(4):
    v=X*cos(j*pi/4)+Z*sin(j*pi/4)
    pipe('Steel',.004,*[p+v*d-Y*h for d,h in [(-.136,.035),(-.123,.078),(-.076,.104),(0,.111),(.076,.104),(.123,.078),(.136,.035)]])
ring('Brass',p-Y*.111,Y,.026,.005,24)
panel('Oak',(0,3.481,2.084),1.984,.206,.124,.016)
panel('Gunmetal',(0,3.465,2.096),.817,.093,.018,.012)
for s in (-1,1):bolt(s*.383,3.465,2.095,.008,'Brass')
# Rear timber kickboard, rails and shovel rack.
for i in range(4):panel('Livery',(0,1.646+i*.167,4.61),1.948,.164,.083)
for x in (-.744,-.316,.316,.744):
    panel('Gunmetal',(x,1.915,4.638),.049,.722,.148)
    for y in (1.646,1.98,2.147):bolt(x,y,4.639)
for y in (2.231,2.515):rod('Brass',(-.95,y,4.563),(.95,y,4.563),.021)
for x in (-.6,.6):rod('Steel',(x,2.184,4.563),(x,2.517,4.563),.012)
# Rounded splash sheet and cast frame behind the ashpan. These bridge the
# smaller boiler casing into the larger crew space, with returned brass edging.
panel('Gunmetal',(0,2.009,2.146),1.144,1.038,.297,.33,.019)
for s in [-1,1]:
    # Diagonal stays under the valance and deep solebars behind the steps.
    pipe('Steel',.033,(s*.93,2.964,2.053),(s*.93,3.074,2.053),(s*.645,3.406,2.053),(s*.462,3.406,2.053))
    panel('Gunmetal',(s*.489,1.249,4.615),.147,.222,1.628,.016)
    rod('Steel',(s*.449,1.107,3.188),(s*.489,1.273,4.529),.054)
    panel('Steel',(s*.46,1.102,4.543),.176,.155,.253,.019)
    for v in (1.111,1.233,1.329):bolt(s*.466,v,4.619,.018,'Steel')
    pipe('Copper',.016,(s*.735,1.522,2.36),(s*.735,1.626,2.75),(s*.894,1.626,2.79),(s*.894,1.626,3.423),(s*.894,1.512,3.473))
    for z in (2.847,3.344):union((s*.894,1.626,z),Z)
panel('Livery',(0,1.274,4.666),1.83,.156,.133,.022)
for i in range(-5,6):bolt(i*.164,1.309,4.667,.014,'Brass')
# Enameled works plates on the backhead.
for x,y,w in [(0,2.481,.202),(.621,2.068,.144),(-.692,2.018,.137),
              (-.234,2.18,.118),(0,1.968,.083),(.234,2.18,.118)]:
    panel('Brass',(x,y,2.488),w,.047,.024,.008)
    panel('Gunmetal',(x,y,2.491),w-.005,.042,.012,.006)
    for s in [-1,1]:bolt(x+s*(w/2-.011),y,2.491,.004,'Brass')
# Black sheet-metal cab and spectacle windows. Leave the gangways clear.
for s in [-1,1]:
    sideplate('Jacket',s,1.029,1.902,2.828,1.682,1.097,.049,.044)
    sideplate('Livery',s,1.036,1.904,2.829,1.582,.932,.019,.043)
    for h in (1.415,2.377):
        sideplate('Brass',s,1.04,h,2.83,1.576,.013,.014,.005,.001)
        for j in range(12):rivet((s*1.037,h+.032,2.095+j*.132),X*s,.012)
    for z in (2.062,3.51):
        sideplate('Jacket',s,1.028,2.895,z,.204,1.211,.118,.027)
        for j in range(9):rivet((s*1.03,2.449+j*.119,z),X*s,.012)
    # The spectacle brow ends at the doorpost. A shallow rolled edge lets
    # the crew see out above the gangway without lifting the whole canopy.
    sideplate('Jacket',s,1.034,3.403,2.775,1.673,.343,.092,.029)
    sideplate('Jacket',s,1.034,3.52,4.105,1.117,.105,.092,.018)
    sideplate('Brass',s,1.042,3.477,3.297,2.663,.014,.013,.004,.001)
    sideplate('Brass',s,1.045,2.556,2.792,1.294,.016,.021,.005,.001)
    sideplate('Livery',s,1.038,2.504,2.792,1.294,.102,.05,.008)
    sideplate('Steel',s,1.042,2.835,2.845,.059,.864,.092,.012)
    sideplate('Steel',s,1.055,2.567,2.808,1.388,.039,.14,.009)
    for z in (2.154,3.417):
        pipe('Nickel',.012,(s*1.039,2.567,z),(s*1.039,3.208,z),(s*1.039,3.245,2.852))
    for j in range(10):rivet((s*1.034,3.356,2.054+j*.158),X*s,.012)
    # The front sheet leaves two arched openings above and beside the barrel.
    panel('Jacket',(s*.917,2.81,2.067),.194,1.393,.101,.034)
    panel('Jacket',(s*.486,3.422,2.046),.994,.236,.089,.023)
    panel('Jacket',(s*.632,2.28,2.067),.654,.406,.117,.055)
    panel('Jacket',(s*.784,2.547,4.64),.327,1.998,.079,.035)
    panel('Jacket',(s*.327,3.361,4.635),.674,.358,.074,.023)
    panel('Jacket',(s*.413,2.272,4.633),.841,.415,.073,.021)
    for j in range(7):bolt(s*.877,2.463+j*.131,4.639,.016,'Steel')
    pipe('Nickel',.012,(s*.817,2.469,1.949),(s*.817,3.304,1.949),(s*.032,3.304,1.949))
panel('Jacket',(0,2.906,2.047),.067,1.061,.115,.013)
panel('Jacket',(0,2.896,4.638),.074,.908,.083,.016)
# Extend the straight window posts above the grab irons for standing crew.
# This cut crosses only upright spans. Keep the roof, lamps and trim rigid.
rise=.145
verts[:]=[(x,y,z+rise if z>2.83 else z) for x,y,z in verts]
for s in (-1,1):
    for z in (2.062,3.51):
        rivet((s*1.03,2.938,z),X*s,.012)
    bolt(s*.877,2.864,4.639,.016,'Steel')
finish('Coachwork')
handwheel((0,0,0),.21,6)
finish('TowerValve')


# Lever, latch and turned wooden grips.
def grip(p,axis,length=.145):
    profile=[(0,.012),(.07,.018),(.17,.019),(.25,.016),(.62,.018),(.78,.022),(.89,.022),(.96,.017),(1,.007)]
    turn('Ebony',p,axis,[(d*length,r) for d,r in profile],24)
    for t in (.08,.23,.84):
        ring('Brass',p+axis*t*length,axis,.019 if t!=.84 else .022,.0018,20,6)
p=V((0,2.071,2.487))
turn('Red',p,Y,[(-.066,.016),(-.018,.033),(0,.034),(.042,.023),(.151,.013),(.207,.018),(.214,.016)],20)
turn('Brass',p,Z,[(-.021,.036),(.016,.034),(.024,.027,.7)],28)
bolt(0,2.071,2.51,.018,'Steel')
turn('Red',p+Y*.208,Z,[(-.02,.019),(.048,.02),(.061,.016)],18)
# Red enamel grip and polished cap stand out against the black quadrant.
turn('Red',p+Y*.208,Z,[(.058,.018),(.064,.027),(.083,.03),(.168,.027),(.19,.034),(.205,.028)],28)
turn('Brass',p+Y*.208,Z,[(.199,.031),(.207,.03),(.216,.019),(.219,.009)],28)
ring('Brass',p+Y*.208+Z*.08,Z,.03,.003)
pipe('Nickel',.005,p+X*.018,p+X*.03+Y*.15,p+X*.029+Y*.188+Z*.113)
finish('Regulator',p)
p=V((.625,1.845,2.602))
handwheel(p,.15,6)
grip(p+X*.142,Z,.093)
finish('Brake',p)
p=V((-.799,2.667,2.648))
rod('Ebony',p,p+Y*.73,.006)
ring('Brass',p,Z,.022,.005)
turn('Brass',p,-Y,[(.01,.005),(.023,.011),(.04,.008)],12)
grip(p-Y*.038,-Y,.17)
finish('Pull',p)
rod('Water',(0,0,0),(0,.253,0),.013,18)
finish('Sight')
# Opposed sliding fire doors, vents and forged handles.
for s,name in [(-1,'LeftDoor'),(1,'RightDoor')]:
    panel('Steel',(s*.143,1.74,2.451),.26,.292,.044,.032,.006)
    for j in (-1,1):
        panel('Gunmetal',(s*.14,1.74+.079*j,2.46),.243,.036,.022,.011,.004)
        for x in (.05,.215):bolt(s*x,1.74+.079*j,2.462)
    pipe('Nickel',.012,(s*.079,1.67,2.463),(s*.079,1.67,2.537),(s*.079,1.811,2.537),(s*.079,1.811,2.463))
    for j in range(3):disc('Gunmetal',s*(.142+.041*j),1.746,2.46,.013,.01,12)
    panel('Brass',(s*.022,1.737,2.454),.012,.252,.008,.004)
    finish(name)
panel('Hearth',(0,1.74,2.408),.514,.262,.004,.039,.001)
finish('Flame')
# Shallow dished shovel and its separate coal load. Origin at the lip.
for j in range(-6,7):
    x=j*.016
    panel('Steel',(x,.027*(j/6)**4,.241-.019*(j/6)**2),.0165,.009,.239-.019*(j/6)**2,.003,.001)
rod('Steel',(0,.001,.162),(0,.052,.39),.023,20,.015)
rod('Oak',(0,.052,.39),(0,.184,1.04),.015,24,.023)
for i in range(3):bolt((i-1)*.049,.013,.19,.007)
finish('Shovel')
for j in range(30):
    x=rng.uniform(-.08,.08)
    p=V((x,.029+rng.uniform(0,.029),rng.uniform(.045,.195)))
    for i in range(2):
        turn('Coal',p,V((rng.uniform(-1,1),1,rng.uniform(-1,1))),[(-.02,.019),(.003,.027),(.023,.014)],5)
finish('Shovelful')
# A separate reusable pointer with a tapered blade and brass boss.
rod('Gunmetal',(-.24,0,0),(.83,0,0),.043,12,.009)
disc('Gunmetal',-.193,0,.012,.073,.026,16)
disc('Brass',0,0,.028,.089,.077,24)
disc('Steel',0,0,.046,.046,.02,12)
finish('Needle')
# Four cranks per side, in the donor chassis' units. Centres match the
# wheel pivots from puffin.py. Rods are a single rigid translation per side.
for s,name in [(-1,'BarL'),(1,'BarR')]:
    for i,z in enumerate([-1.58,0.,1.58,3.16]):
        p=V((s*.938,.399,z-.133))
        if i:
            sideplate('Steel',s,1.098,p.y,p.z-.79,1.47,.107,.086,.039,.008)
            sideplate('Nickel',s,1.104,p.y,p.z-.79,1.294,.079,.024,.038,.006)
            sideplate('Gunmetal',s,1.108,p.y,p.z-.79,1.186,.043,.008,.019,.004)
        turn('Steel',p,s*X,[(-.036,.088),(.05,.094),(.071,.116),(.166,.116),(.18,.102,.6)],24)
        turn('Brass',p+X*s*.18,s*X,[(0,.078),(.014,.074,.43)],20)
        turn('Steel',p+X*s*.191,s*X,[(0,.055),(.03,.055),(.035,.048,.6)],6)
        rod('Nickel',p+X*s*.216,p+X*s*.233,.023)
    finish(name)

# Tender body in metres. Rounded water tank with a flat rear apron, pressed
# inspection sheets, rolled bunker lip and a sloping, open coal extension.
for h,w in ((.641,1.674),(1.497,1.625)):
    panel('Gunmetal',(0,h,1.619),w,.077,3.238,.019)
panel('Jacket',(0,1.063,1.547),1.553,.814,3.094,.077,.011)
panel('Steel',(0,.577,1.611),1.583,.198,.151,.033)
panel('Gunmetal',(0,.537,-1.499),1.594,.181,.12,.023)
for s in [-1,1]:
    sideplate('Gunmetal',s,.682,.558,0,3.063,.179,.173,.032)
    sideplate('Livery',s,.787,1.081,0,3.042,.786,.037,.074,.006)
    for h in (.741,1.42):
        for i in range(26):rivet((s*.787,h,-1.41+i*.113),s*X,.011)
        sideplate('Brass',s,.792,h+(.038 if h<1 else -.038),0,2.831,.012,.009,.005,.001)
    for z in (-1.436,-.998,.998,1.436):
        sideplate('Steel',s,.798,1.081,z,.053,.643,.026,.018)
        for i in range(6):rivet((s*.798,.814+i*.106,z),s*X,.011)
    for z in (-1.222,1.222):
        sideplate('Jacket',s,.799,1.08,z,.314,.474,.021,.039)
        for j in range(4):sideplate('Steel',s,.814,1.013+.047*j,z,.213,.029,.025,.012)
    for z in (-1.548,1.548):
        pipe('Nickel',.014,(s*.768,.706,z),(s*.844,.706,z),(s*.844,1.462,z),(s*.768,1.462,z))
        rod('Gunmetal',(s*.737,.227,z),(s*.737,.656,z),.023)
        for j in (0,1):panel('Steel',(s*.74,.24+j*.201,z+.094),.222,.034,.188)
    # Side water-level inspection taps and the short rear wash hose.
    for j in range(3):
        h=.885+j*.178
        turn('Brass',(s*.651,h,1.525),Z,[(0,.03),(.07,.027),(.093,.014)],8)
        rod('Red',(s*.651,h,1.61),(s*.704,h,1.61),.008)
    pipe('Gunmetal',.028,(s*.484,.593,1.587),(s*.484,.508,1.737),(s*.44,.289,1.735),(s*.269,.204,1.698),(s*.192,.436,1.621))
    union((s*.484,.419,1.734),Y,.027)
    # Rolled coal boards. Sides flare at the top and slope down to the filler deck.
    profile=[(-1.438,1.477),(-1.438,1.903),(-1.38,1.982),(-1.287,2.01),(.198,2.01),(.271,1.987),(.646,1.626),(.656,1.477)]
    rings=[]
    for off in [0,.049]:
        rings.append([vertex((s*(.679+off+(h-1.477)*.094),h,z)) for z,h in profile])
    join('Jacket',*rings,False)
    for idx in rings:face('Jacket',idx,False)
    pipe('Steel',.032,*[(s*(.701+(h-1.477)*.094),h,z) for z,h in profile])
    for j in range(14):rivet((s*.777,1.956,-1.29+j*.113),X*s,.012)
    for z in (-1.369,-.857,-.312,.184):
        rod('Gunmetal',(s*.737,1.514,z),(s*.787,1.991,z),.024,8)
        for h in (1.584,1.888):rivet((s*(.753+.094*(h-1.51)),h,z),X*s,.013)
    # Rear signal lamp, pipe guard and ladder.
    disc('Gunmetal',s*.558,1.409,1.686,.092,.156,24)
    disc('Red',s*.558,1.409,1.694,.071,.029,24)
    ring('Brass',(s*.558,1.409,1.689),Z,.074,.006)
    pipe('Steel',.022,(s*.208,.407,1.582),(s*.208,.407,1.778),(s*.208,1.782,1.778),(s*.208,1.782,1.513),(s*.208,1.52,1.513))
for j in range(6):rod('Nickel',(-.21,.445+j*.211,1.78),(.21,.445+j*.211,1.78),.015)
panel('Gunmetal',(0,1.732,-1.382),1.427,.468,.082,.036)
panel('Jacket',(0,1.73,.568),1.409,.417,.083,.048)
pipe('Steel',.026,(-.71,1.944,.242),(-.644,1.944,.513),(.648,1.944,.513),(.71,1.944,.242))
# Hinged water filler. Keep the inner bore open.
p=V((0,1.532,.998))
turn('Steel',p,Y,[(0,.32),(.028,.32),(.047,.272),(.152,.262),(.167,.276,.54),(.176,.276),(.176,.223),(.004,.223)],40,True)
for i in range(12):
    a=i*tau/12
    rivet(p+X*(.294*cos(a))+Z*(.294*sin(a))+Y*.031,Y,.011)
rod('Steel',(-.213,1.716,1.273),(.213,1.716,1.273),.032)
for x in (-.16,.16):panel('Gunmetal',(x,1.623,1.301),.054,.204,.076)
finish('Cistern')
turn('Jacket',p+Y*.179,Y,[(0,.292),(.024,.292,.32),(.039,.273),(.052,.229)],40)
ring('Steel',p+Y*.204,Y,.279,.01)
pipe('Brass',.015,(-.1,1.746,.926),(-.1,1.833,.926),(.1,1.833,.926),(.1,1.746,.926))
finish('Filler',(0,1.716,1.273))

# Jagged anthracite. Three coarse fracture planes and a chipped crown per
# chunk, closely packed over a dark bed that sinks as each shovel is taken.
panel('Coal',(0,1.603,.453),1.332,.147,1.815,.027)
for row in range(21):
    for col in range(15):
        x=(col-7)*.084+rng.uniform(-.023,.023)
        z=-1.269+row*.082+rng.uniform(-.028,.028)
        crest=max(0,1-(x/.81)**2-((z+.514)/1.078)**2)
        y=1.748+.364*crest+rng.uniform(-.039,.049)
        r=rng.uniform(.052,.105)
        count=rng.randint(5,8)
        angle=rng.random()*tau
        rings=[]
        for h,scale in [(-.134,.86),(.004,1),(.057,.631)]:
            loop=[]
            for j in range(count):
                a=j*tau/count+angle
                radius=r*scale*rng.uniform(.81,1.18)
                loop.append(vertex((x+radius*cos(a),y+h+rng.uniform(-.021,.021),z+radius*sin(a))))
            rings.append(loop)
        join('Coal',rings[0],rings[1],False)
        join('Coal',rings[1],rings[2],False)
        face('Coal',rings[2],False)
finish('BunkerLoad')

# Equalising springs, oil boxes and bogie pivots. Reuse for front and rear.
for z in [-.336,.336]:
    rod('Gunmetal',(-.662,.244,z),(.662,.244,z),.059,16)
    for s in (-1,1):
        sideplate('Graphite',s,.712,.249,z,.212,.202,.114,.044,.008)
        turn('Steel',(s*.707,.244,z),X*s,[(0,.076),(.024,.077),(.036,.061,.37)],16)
        turn('Brass',(s*.742,.244,z),X*s,[(0,.039),(.014,.032)],6)
        for i in range(4):
            l=.251-i*.042
            pipe('Steel',.012,(s*.692,.439,z-l),(s*.692,.346-i*.014,z),(s*.692,.439,z+l))
        for end in [-1,1]:rod('Steel',(s*.672,.286,z+end*.114),(s*.672,.485,z+end*.114),.019)
for s in [-1,1]:
    sideplate('Gunmetal',s,.686,.483,0,1.142,.077,.158,.023)
    for j in [-1,1]:rivet((s*.689,.48,j*.502),X*s,.018)
    rod('Graphite',(s*.641,.17,0),(s*.641,.488,0),.069)
    for j in range(6):ring('Steel',(s*.641,.224+.031*j,0),Y,.074,.013,16,6)
finish('TruckFrame')

# Narrow gauge goods wagon. One mesh shared by both frames, separate rotating axles.
for i in range(-8,9):panel('Oak',(i*.097,.69,1.363),.095,.069,2.726,.005)
for s in (-1,1):
    panel('Gunmetal',(s*.687,.551,1.346),.115,.164,2.692,.014)
    panel('Livery',(0,.571,s*1.316+.061),1.74,.185,.122)
    for x in (-.705,-.641,-.51,.51,.641,.705):
        bolt(x,.571,s*1.316+.065,.02)
    for z in (-1.288,-.436,.436,1.288):
        panel('Steel',(s*.841,.748,z+.031),.048,.318,.062)
        ring('Brass',(s*.86,.887,z),X,.054,.009,20,6)
    for z in (-.879,.879):
        for i in range(4):
            length=.32-i*.046
            pipe('Steel',.016,(s*.681,.495,z-length),(s*.681,.387-i*.024,z),(s*.681,.495,z+length))
        panel('Gunmetal',(s*.655,.28,z+.094),.136,.194,.188,.029)
        rod('Brass',(s*.71,.266,z),(s*.741,.266,z),.056,8)
    panel('Steel',(0,.467,s*1.405+.118),.16,.113,.236)
    ring('Gunmetal',(0,.468,s*1.536),Y,.093,.024,20)
finish('GoodsFrame')
for s in (-1,1):
    for j in range(4):
        panel('Livery' if j==0 else 'Oak',(s*.789,.798+j*.146,1.35),.063,.143,2.7)
        panel('Oak',(0,.798+j*.146,s*1.322+.03),1.524,.143,.06)
    for z in (-1.293,-.436,.436,1.293):
        panel('Steel',(s*.846,1.052,z+.032),.049,.594,.064)
        for j in range(4):rod('Nickel',(s*.868,.803+j*.146,z),(s*.881,.803+j*.146,z),.013,6)
    for x in (-.65,.65):
        panel('Steel',(x,1.024,s*1.362+.018),.069,.616,.036)
        for j in range(4):bolt(x,.804+j*.146,s*1.364+.018,.014)
finish('DropSides')
rod('Gunmetal',(-.667,0,0),(.667,0,0),.049)
for s in (-1,1):
    p=V((s*.523,0,0))
    turn('Steel',p,X*s,[(-.075,.279),(-.055,.279),(-.043,.263),(.045,.263),(.051,.247),(.051,.197),(-.075,.197)],32,True)
    turn('Gunmetal',p,X*s,[(-.064,.097),(.063,.092),(.074,.078)])
    for j in range(8):rod('Steel',p,p+(Y*cos(j*tau/8)+Z*sin(j*tau/8))*.209,.018,8)
finish('GoodsAxle')

bpy.ops.export_scene.gltf(filepath=str(out/'cab.glb'),export_format='GLB',export_animations=False,
                           export_vertex_color='ACTIVE',export_all_vertex_colors=True)

# Seamless material channels for soot, pitting and fine scratches.
size=512
noise=np.random.default_rng(28)
def octave(n):
    seed=noise.normal(0,1,(n,n))
    x=np.arange(size)*n/size
    i=x.astype(int)
    t=x-i
    t=t*t*(3.-2*t)
    def interp(a):return a[:,i]*(1-t)+a[:,(i+1)%n]*t
    return interp(interp(seed).T).T
g=sum(octave(2**i)*(.8**i) for i in range(2,10))
b=octave(128)*.52+octave(256)*.42+octave(512)*.3
scratches=np.zeros((size,size))
for i in range(1350):
    a=rng.random()*tau
    u=np.arange(0,rng.expovariate(.085),.45)
    x=(rng.randrange(size)+u*cos(a)).astype(int)%size
    y=(rng.randrange(size)+u*sin(a)).astype(int)%size
    scratches[y,x]=rng.uniform(.23,.88)
image=bpy.data.images.new('Forge',width=size,height=size,alpha=False)
image.colorspace_settings.name='Non-Color'
image.pixels.foreach_set(np.clip(np.stack([.51+.25*g,.5+.24*b,scratches,np.ones_like(b)],axis=-1),0,1).astype('float32').ravel())
image.filepath_raw=str(out/'forge.png')
image.file_format='PNG'
image.save()
