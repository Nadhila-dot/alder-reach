"""Alder Reach botanical collection. Run in a blank Blender 4.5 background session
or with bpy 4.5.3. Each object is a complete plant with a local ground pivot.
The GLB is the shipping asset. Open the blend to edit the individual meshes.
"""
from pathlib import Path
from random import Random
from math import pi, tau, sin, cos, exp
import bpy
from mathutils import Vector as V

HERE = Path(__file__).resolve().parent
Z = V((0, 0, 1))
X = V((1, 0, 0))
Y = V((0, 1, 0))
seed = Random(54991)
rand = seed.uniform
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
bpy.context.preferences.filepaths.save_version = 0
mat = bpy.data.materials.new("Woodland | leaf pigments")
mat.use_nodes = True
nodes = mat.node_tree.nodes
pigment = nodes.new("ShaderNodeVertexColor")
pigment.layer_name = "Pigment"
pigment.location = (-410, 220)
mat.node_tree.links.new(pigment.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
nodes["Principled BSDF"].inputs["Roughness"].default_value = .69

def compass(a):
    return X*cos(a) + Y*sin(a)

def tone(c, k):
    return tuple(min(.99, v*k) for v in c)

# U bands select leaf / bark / end grain / shelf fungus / flowers / stems in
# the Godot material. Keep each island inset to survive mesh quantisation.
LEAF, BARK, GRAIN, SHELF, PETAL, STEM = range(6)
stem = (.128, .155, .037)
wood = (.64, .49, .35)
heart = (.305, .143, .058)

class Specimen:
    def __init__(self):
        self.xyz, self.uv, self.col, self.faces = [], [], [], []

    def point(self, p, c, band, u, v):
        self.xyz.append(p)
        self.uv.append((band + .01+.98*u, 1.-v))
        self.col.append((*c, 1.))
        return len(self.xyz)-1

    def stitch(self, row, prev):
        if prev:
            for i in range(len(row)-1):
                self.faces.append((prev[i], prev[i+1], row[i+1], row[i]))

    def tube(self, path, radii, sides, color, band=STEM, rough=0, cap=False):
        prev = None
        side = X if abs((path[-1]-path[0]).normalized().x)<.8 else Y
        noise = [rand(-rough, rough) for _ in range(sides)]
        for j, (p, radius) in enumerate(zip(path, radii)):
            along = (path[min(j+1, len(path)-1)]-path[max(0, j-1)]).normalized()
            edge = along.cross(side).normalized()
            side = edge.cross(along)
            row = []
            f = j/(len(path)-1)
            for i in range(sides+1):
                a = tau*i/sides
                r = radius*(1.+noise[i%sides]+rough*.4*sin(a*3+j))
                pos = p+(side*cos(a)+edge*sin(a))*r
                row.append(self.point(pos, tone(color, .73+.27*f), band, i/sides, f))
            self.stitch(row,prev)
            prev = row
        if cap:
            hub = self.point(path[-1], heart, GRAIN, .5, .5)
            rim = [self.point(self.xyz[idx], heart, GRAIN, .5+.48*cos(tau*i/sides),
                              .5+.48*sin(tau*i/sides)) for i,idx in enumerate(prev)]
            for i in range(sides):
                self.faces.append((hub, rim[i], rim[i+1]))

    def blade(self, base, axis, span, lift, color, steps=5, serration=0, band=LEAF, fold=.16):
        # Compound curve with a rolling outer margin and a cupped blade.
        prev = None
        twist = rand(-.45,.45)
        tangent = axis.normalized()
        for j in range(steps+1):
            t = j/steps
            mid = base+axis*t+Z*(lift*sin(pi*t))
            side = span*cos(t*twist)+tangent.cross(span)*sin(t*twist)
            width = (.05+.95*sin(pi*t**.88)**.77)*(1.-serration if j%2 else 1.)
            row = []
            for s in (-1,0,1):
                p = mid+side*(width*s)+Z*(abs(s)*width*span.length*fold)
                if j>0 and j<steps:
                    p += tangent*(abs(s)*serration*span.length*(.29 if j%2 else -.54))
                c = tone(color, (.58+.59*t)*(.92 if s==-1 else (1.11 if s==0 else 1.)))
                row.append(self.point(p, c, band, .5+.5*s, t))
            self.stitch(row, prev)
            prev = row

    def finish(self, title, habitat, x, y):
        mesh = bpy.data.meshes.new(title)
        mesh.from_pydata(self.xyz,[],self.faces)
        mesh.validate()
        mesh.update()
        layer = mesh.uv_layers.new(name="Tissue")
        attr = mesh.color_attributes.new(name="Pigment",type='FLOAT_COLOR',domain='POINT')
        for i, c in enumerate(self.col):
            attr.data[i].color=c
        for poly in mesh.polygons:
            poly.use_smooth=True
            for i in poly.loop_indices:
                layer.data[i].uv=self.uv[mesh.loops[i].vertex_index]
        mesh.materials.append(mat)
        obj = bpy.data.objects.new(title,mesh)
        group = bpy.data.collections.get(habitat)
        if not group:
            group = bpy.data.collections.new(habitat)
            scene.collection.children.link(group)
        group.objects.link(obj)
        obj.location=(x,y,0)
        print(title, len(mesh.loop_triangles), "triangles")

def fern(young):
    plant = Specimen()
    # Fronds rise tightly together, open in two uneven ranks, then arch down.
    for j in range(7 if young else 10):
        out = compass(j*2.399+rand(-.22,.22))
        across = Z.cross(out)
        age = j/10.
        reach = (.18+.7*age)*rand(.84,1.1)
        high = (.92-.68*age)*rand(.83,1.12)
        length = .75 if young else 1.
        bow = rand(-.16,.16)
        def spine(t):
            return length*(out*(reach*t**1.32)+Z*(-.045+high*t+.29*sin(t*2.81))+across*bow*t*t)
        plant.tube([spine(i/9) for i in range(10)],[.009-.0075*i/9 for i in range(10)],3,stem)
        shade = rand(.73,1.24)*(1.-age*.38)
        for i in range(13):
            t = .17+i*.062
            w = length*(.017+.14*sin(pi*(.15+i*.069))**.71)*(1.-.37*t)
            for sign in (-1,1):
                k=t+.017*sign
                tip=spine(k+.042)-spine(k)
                lateral=(across*sign+out*.22+Z*rand(-.43,.32))*w*rand(.81,1.13)
                base=spine(k)
                tip+=lateral
                rib=Z.cross(tip).normalized()*min(.022,w*.27)
                col=tone((.061,.128,.018) if not young else (.091,.165,.024),shade*(.77+t*.45))
                # Tapered leaflets, lifted central ridge and offset pointed tip.
                ids=[plant.point(base+tip*u+rib*v+Z*h, tone(col,c), LEAF, .5+.5*v,u)
                     for u,v,h,c in [(0,0,0,.54),(.37,-1,0,.87),(.43,0,.014,1.1),
                                     (.3,1,.002,1.),(.79,-.54,.004,1.),(1.,0,-.008,1.24),(.78,.65,0,1.13)]]
                for face in [(0,1,2,3),(1,4,5,2),(2,5,6,3)]:
                    plant.faces.append(tuple(ids[n] for n in face))
    for j in range(3 if young else 1):
        dr=compass(j*2.4)
        base=dr*.11+Z*rand(.43,.63)
        path=[-Z*.04,base*.61,base]
        for i in range(1,18):
            a=tau*i/12
            r=.049*(1.-.56*i/17)
            path.append(base+dr*(.049-r*cos(a))+Z*r*sin(a))
        plant.tube(path,[.007,.007]+[.009]*18,5,(.156,.257,.048))
    return plant

def grape(small):
    plant = Specimen()
    for j in range(7 if small else 12):
        out=compass(j*2.4+rand(-.32,.32))
        side=Z.cross(out)
        length=rand(.46,.82) if small else rand(.72,1.23)
        tip=(out*rand(.32,.75)+Z*(1.14-j*.052))*length
        base=out*.035-Z*.07
        path=[base,tip*.42-out*.08,tip*.75,tip]
        plant.tube(path,[.014,.009,.006,.001],4,(.173,.076,.021))
        bronze = (j==2 or (small and j==5))
        pigment = (.117,.039,.015) if bronze else (.032,.071,.019)
        for k in range(3):
            root=path[k].lerp(path[k+1],.58)
            radial=out*cos(2.1*k)+side*sin(2.1*k)
            bend=Z.cross(radial)
            arm=(radial+out*.45+Z*rand(-.18,.63)).normalized()*rand(.2,.38)
            plant.tube([root,root+arm],[.004,.001],3,(.156,.085,.028))
            for n in range(7):
                s=-1 if n%2 else 1
                p=root+arm*(.19+n*.129)
                if n==6:p=root+arm
                delta=(arm.normalized()*(1. if n==6 else .42)+bend*(s if n<6 else 0)+Z*rand(-.29,.42)).normalized()
                size=rand(.09,.166)*(.74 if small else 1.)
                col=tone(pigment,rand(.64,1.53)*(.65+.26*k))
                plant.blade(p,delta*size,(Z.cross(delta)+Z*rand(-.59,.59))*.33*size,.017,col,6,.32,fold=-.3)
    return plant

def wetland(iris):
    plant=Specimen()
    for i in range(24 if iris else 33):
        out=compass(i*2.4)
        h=rand(.46,1.05) if iris else rand(.7,1.53)
        length=rand(.09,.54)
        droop=rand(.35,.65) if i%4 else rand(.82,1.05)
        color=rand(.6,1.3)
        plant.blade(out*rand(.03,.19)-Z*.13,out*length+Z*h*droop,
                    (Z.cross(out)+out*.25)*(.049 if iris else .026),h*.26,
                    tone((.083,.194,.077) if iris else (.147,.233,.047),color),6,fold=.45)
    for i in range(3):
        out=compass(i*2.4)
        p=out*.15+Z*(rand(.65,.91) if iris else rand(.91,1.42))
        axis=(Z+out*.16).normalized()
        plant.tube([out*.064-Z*.1,p*.52,p],[.009,.007,.005],5,stem)
        if iris:
            for k in range(6):
                d=compass(k*tau/6)
                lower=k%2
                plant.blade(p,d*(.084 if lower else .033)+Z*(-.05 if lower else .084),
                            Z.cross(d)*.033,.048 if lower else .02,
                            (.18,.122,.487) if lower else (.351,.276,.726),6,0,PETAL,-.61)
                if lower:plant.blade(p+Z*.005,d*.047+Z*.018,Z.cross(d)*.009,.022,(.85,.51,.07),4,0,PETAL)
        else:
            plant.tube([p+axis*h for h in [0,.013,.17,.19,.205,.32]],
                       [.014,.022,.024,.014,.003,.001],9,(.123,.045,.014),STEM,.14)
    return plant

def fireweed():
    plant=Specimen()
    for i in range(4):
        out=compass(i*2.4)
        start=out*.129-Z*.068
        stalk=out*rand(.066,.39)+Z*rand(.88,1.54)
        plant.tube([start,start+stalk*.58,start+stalk],[.008,.005,.001],5,(.182,.059,.024))
        for k in range(18):
            t=.09+.034*k
            dr=compass(k*2.4)
            plant.blade(start+stalk*t,(dr+Z*(t-.32))*rand(.11,.23),Z.cross(dr)*.022,.026,(.077,.186,.053),4)
        for k in range(22):
            t=.682+.014*k
            dr=compass(k*2.4)
            base=start+stalk*t
            bud=base+dr*(1.-t)*.25+Z*.021
            plant.tube([base,bud],[.0027,.002],3,(.32,.067,.06))
            w=.029 if k<14 else (.025-.0025*(k-13))
            for a in range(4):
                petal=Z*cos(pi*a/2+.66)+Z.cross(dr)*sin(pi*a/2+.66)
                plant.blade(bud,(petal+dr*(.43 if k<14 else 1.3))*w,dr.cross(petal)*w*.52,
                            .002,(.42,.126,.218) if k<14 else (.16,.037,.081),2,0,PETAL,.54)
    return plant

def shelf(log, p, out, size):
    # Concentric brackets, scalloped lip with a pale growing edge.
    side=Z.cross(out)
    row=None
    for r,h,c in [(.02,.19,(.11,.045,.02)),(.62,.15,(.33,.109,.033)),(.92,.03,(.46,.205,.053)),
                  (1.,0,(.83,.59,.29)),(.93,-.12,(.69,.45,.21)),(.34,-.34,(.21,.104,.048)),(.02,-.41,(.09,.041,.021))]:
        nxt=[]
        for i in range(16):
            a=(i/15.-.5)*3.51
            edge=1.+.06*cos(a*7.2)+.046*sin(a*13.)
            d=(out*cos(a)+side*sin(a)*1.19)*edge+Z*(.061*cos(a*4.9)-.11*sin(a*2.7))
            nxt.append(log.point(p+size*(d*r+Z*h),c,SHELF,i/15.,r))
        log.stitch(nxt,row)
        row=nxt

def snag(fallen):
    log=Specimen()
    axis=X if fallen else Z
    a,b=(Y,Z) if fallen else (X,Y)
    pivot=Z*.166-X*1.69 if fallen else -Z*.25
    def ring(t,angle):
        # Fragmented cambium wraps a recessed splintered heartwood column.
        length=3.38 if fallen else 1.98
        split=(.04+.31*sin(angle+.94)+.09*sin(5*angle)+.029*cos(17*angle)+.037*sin(31*angle))*(.32 if fallen else 1.)
        # The split runs uphill to a single hinge. Two thin shards remain.
        if not fallen:
            split+=.19*exp(-((angle-1.18)/.114)**2)+.23*exp(-((angle-1.78)/.07)**2)
        end=pivot+axis*(t*length+split*t**10)
        end+=a*(.07*sin(5*t)+.079*t)+b*(.04*sin(3*t)+.058*t)
        radius=(.295 if fallen else .38)*(1.-t*.28+.48*exp(-t*10))
        radius*=1.+.059*cos(5*angle+t)+.043*sin(11*angle+2*t)+.023*sin(26*angle)
        return end, (a*cos(angle)+b*sin(angle))*radius
    row=None
    for t in [0,.062,.147,.26,.41,.58,.73,.84,.93,1.]:
        nxt=[]
        for i in range(65):
            angle=i*tau/64
            p,r=ring(t,angle)
            color=tone(wood,(.91+.13*cos(angle*7))*(1. if fallen else min(1.,.44+2.*t)))
            nxt.append(log.point(p+r,color,BARK,i/64,t))
        log.stitch(nxt,row)
        row=nxt
    for end in (0.,1.):
        row=None
        for factor in [1,.935,.878,.752,.42,.12,0.001]:
            nxt=[]
            for i in range(65):
                angle=i*tau/64
                p,r=ring(end,angle)
                pos=p*factor+(pivot+axis*end*(3.38 if fallen else 1.98))*(1.-factor)+r*factor-axis*(.28*end*(1.-factor**3))
                col=tone(heart, .21+factor*.88 if factor<.99 else .48)
                nxt.append(log.point(pos,col,GRAIN,.5+.47*factor*cos(angle),.5+.47*factor*sin(angle)))
            log.stitch(nxt,row)
            row=nxt
    # A few irregular whorls. Most of the twigs have snapped off at their collars.
    for i in range(8 if fallen else 6):
        angle=[.45,2.81,2.07,.24,2.98,1.1,2.5,1.65][i] if fallen else i*2.4
        p,r=ring([.13,.15,.18,.47,.48,.73,.75,.77][i],angle)
        k=[.91,.37,.14,.23,1.44,.18,.58,.19][i]
        twig=(r.normalized()*rand(.18,.42)+axis*.31)*k
        elbow=p+r+twig*.42
        tip=p+r+twig+Z*.043
        log.tube([p+r*.68,elbow,tip],[.085,.043,.032 if k<.6 else .019],8,wood,BARK,.29,True)
        if k>.83:
            log.tube([elbow,elbow+Z*.14+twig*.12,elbow+Z*.19+twig*.36],[.032,.021,.01],6,wood,BARK,.23,True)
    if not fallen:
        for i in range(9):
            d=compass(tau*i/9)
            q=Z*rand(.31,.64)
            log.tube([q+d*.17,Z*.14+d*.49,d*.71,d*rand(.84,1.37)-Z*.35],
                     [.215,.172,.086,.026],9,wood,BARK,.23,True)
    for side in (-1,1):
        base=rand(.18,.63) if fallen else rand(.31,.61)
        for i in range(5 if side==1 else 3):
            t=base+i*.039
            angle=(.56 if side==1 else 2.51)+rand(-.33,.33) if fallen else side*.5+rand(-.48,.48)
            p,r=ring(t,angle)
            shelf(log,p+r*.88,side*Y if fallen else compass(angle),rand(.069,.14))
    return log

def ledge(steep):
    """A bedding plane outcrop. Split plates share dip, strike and fracture lines."""
    rock=Specimen()
    for i in range(12 if steep else 8):
        row,col=divmod(i,4)
        height=rand(.46,.84) if steep else rand(.31,.49)
        w=rand(.61,1.06)
        depth=rand(.53,.84)
        pivot=X*((col-1.5)*1.13+rand(-.21,.21))+Y*(row*.41+rand(-.24,.2))+Z*(row*.37-.14)
        # A low, broken toe, a near-vertical joint and chipped rims.
        rim=[(-1.,-.63),(-.51,-1.),(.17,-.93),(.68,-.95),(.98,-.55),
             (.95,.46),(.51,.96),(-.28,1.),(-.92,.7),(-1.,.31)]
        radii=[rand(.89,1.1) for _ in rim]
        cut=rand(-.19,.18)
        prev=None
        for j,(h,s) in enumerate([(-1.72,.77),(-.46,1.),(.21,1.02),(.76,.96),(.96,.88),(1.,.62),(1.04,.014)]):
            row_ids=[]
            for k,(u,v) in enumerate(rim):
                f=radii[k]*s
                x=w*(u*f+h*cut+rand(-.047,.047))
                y=depth*(v*f+h*.19+rand(-.051,.051))
                p=pivot+X*x+Y*y
                z=h*height+.108*p.x+.25*p.y+rand(-.044,.044)
                if j==0:z=-1.42
                pos=p+Z*z
                row_ids.append(rock.point(pos,tone((.77,.81,.88),rand(.85,1.)*(.67+.31*max(0,h))),STEM,
                                          .5+u*.47,.5+v*.47))
            rock.stitch(row_ids+[row_ids[0]],prev+[prev[0]] if prev else None)
            prev=row_ids
        rock.faces.append(tuple(prev))
    return rock

fern(False).finish("Ladyfern","Creek shade",-3,0)
fern(True).finish("Crozier","Creek shade",-1.65,0)
grape(False).finish("Mahonia","Forest edge",0,0)
grape(True).finish("Holly","Forest edge",1.67,0)
fireweed().finish("Fireweed","Forest edge",3,0)
wetland(True).finish("Blueflag","Shoreline",-2.88,2.45)
wetland(False).finish("Reedmace","Shoreline",-1.35,2.45)
snag(True).finish("Windthrow","Deadwood",1.7,2.45)
snag(False).finish("Cedar","Deadwood",0,4.45)

ledge(False).finish("Shale","Outcrop",5,0)
ledge(True).finish("Schist","Outcrop",5,4)
for name in ["Shale","Schist"]:
    obj=bpy.data.objects[name]
    for poly in obj.data.polygons:
        poly.use_smooth=False
    bevel=obj.modifiers.new("Worn fracture edges",'BEVEL')
    bevel.width=.033
    bevel.segments=2
    bevel.limit_method='ANGLE'
    bevel.angle_limit=.56
    obj.modifiers.new("Face weighting",'WEIGHTED_NORMAL')

# Model origins stay at grade in their own coordinate systems. In the .blend
# they are spaced apart on a study table, in the game we instance local meshes.
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.shading.color_type='VERTEX'
            space.shading.show_cavity=True
            space.region_3d.view_location=(0,1.9,.54)
            space.region_3d.view_rotation=(.863,.49,0,0)
            space.region_3d.view_distance=8.6
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Alder Reach.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(HERE.parent/'assets/habitat/woodland.glb'),
    export_format='GLB',export_apply=True,export_texcoords=True,export_vertex_color='ACTIVE',
    export_yup=True,export_animations=False,export_cameras=False,export_lights=False)

