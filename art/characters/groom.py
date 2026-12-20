"""Editable Blender guides drive trimmed ribbons, with two detail overlays."""
from studio import Skin,spline,pigment,clamp,mix
from math import pi,tau,sin,cos,acos
from mathutils import Vector as V
import random
import bpy


def groom(hero):
    rng=random.Random(9014 if hero.male else 5021)
    rand=rng.uniform
    layers=[Skin(hero,'Groom'+n,'Fibre') for n in ['Base','Body','Wisp']]
    for m in layers:
        m.scale=hero.head
        m.flow_normals=[]
    guides=bpy.data.curves.new('Strand guides','CURVE')
    guides.dimensions='3D'
    guides.resolution_u=3
    gobj=bpy.data.objects.new('Groom guides',guides)
    bpy.context.collection.objects.link(gobj)
    gobj.hide_render=True
    gobj.hide_set(True)
    gobj.select_set(False)

    def card(points,width,axis,level,tile,chain=None,fringe=False):
        m=layers[level]
        # Retain the actual authoring curves in the Blender sources.
        guide=guides.splines.new('POLY')
        guide.points.add(len(points)-1)
        for pt,p in zip(guide.points,points):
            pt.co=(*hero.head(p),1.)
            pt.radius=width
        # Keep the full spline editable. At export drop near-collinear
        # samples, retaining the tighter radius through a curl or a tip.
        path=[V(p) for p in points]
        if not hero.male and len(path)>10:
            step=.00038 if level==2 else .00030
            reduced=[path[0]]
            for j in range(1,len(path)-1):
                chord=path[j+1]-reduced[-1]
                deviation=(path[j]-reduced[-1]).cross(chord.normalized()).length
                if chord.length>.028 or deviation>step:reduced.append(path[j])
            path=reduced+[path[-1]]
        u=V(axis).normalized()
        shade=pigment(rng.choice(['24201e','2b231f','241d1b','2f2621'] if hero.male else
                               ['453029','49352c','553b2d','4a3328','51372b','402b23','5c4235']))
        gust=rand(-.059,.059)

        if not hero.male:
            # Parameterize the bake by physical length. Adaptive tessellation
            # would otherwise stretch highlights through the long straight runs.
            arc=[0.]
            for a,b in zip(path,path[1:]):arc.append(arc[-1]+(a-b).length)
            offset=rand(-.58,.58)
        for j,c in enumerate(path):
            t=j/(len(path)-1) if hero.male else arc[j]/arc[-1]
            f=(path[min(j+1,len(path)-1)]-path[max(0,j-1)]).normalized()
            u=u-f*u.dot(f)
            if u.length<.0001:u=f.orthogonal()
            u.normalize()
            u=(u+f.cross(u)*gust).normalized()
            radius=width*(.72+.28*sin(t*pi))*(1.-.92*t**4)*.5
            if not hero.male:
                # Follow the surface through the crown, then transport the
                # frame down the free end. This avoids a turn edge-on at the part.
                n=V((c.x*1.32,max(-.018,c.y-1.61),c.z+.012))
                plane=f.cross(n)
                if plane.length>.004:
                    plane.normalize()
                    if plane.dot(u)<0:plane.negate()
                    u=u.lerp(plane,.61 if c.y>1.59 else .23).normalized()
                width_dir=(u+f.cross(u)*(offset+.29*sin(7*t+offset))).normalized()
                radius=.5*width*(.58+.42*sin(min(t*7.,pi/2)))*(1.-.51*t**4)
            else:
                # Let the normal follow the curl without laying every
                # turn flat against the scalp.
                plane=f.cross(V((c.x*1.6,c.y-1.616,c.z+.014)))
                if plane.length>.001:
                    plane.normalize()
                    if plane.dot(u)<0:plane.negate()
                    u=u.lerp(plane,.32).normalized()
                width_dir=u
            if not hero.male and not chain:
                # Hide wide cut ends at the roots, preserving a dark bed
                # underneath the independently lit flow at the part.
                if level!=0:radius*=.42+.58*clamp(t/.134)
            if chain and chain.startswith('Temple'):
                radius*=1.-.81*t**2
            if fringe:
                radius*=(.66+.34*sin(pi*t))*(1.-.43*t*t)
            # A shared scalp normal stops every overlapping ribbon catching
            # a separate stripe of skylight. Keep the shading frame square
            # to the fibre, including the uphill side of a wave.
            radial=V((c.x*1.54,max(-.021,c.y-1.604)*.91,c.z+.019))
            if chain and chain.startswith('Back'):
                # Keep the highlight wrapped around the fall after it leaves
                # the skull. The upper surface turns toward the sky at the knot.
                roll=clamp((c.z-.084)/.045)
                tail_normal=V((c.x*1.27,.042*(1.-roll),c.z-.112))
                radial=radial.lerp(tail_normal,.91)
            screen=width_dir.cross(f)
            if screen.dot(radial)<0:screen.negate()
            projected=radial-f*radial.dot(f)
            normal=projected.normalized().lerp(screen,.18 if hero.male else .16).normalized()
            # The ambient normal follows the volume of a short curl, even
            # at its turning points. Use its true tangent for the highlight.
            if hero.male:
                normal=normal.lerp(radial.normalized(),.63).normalized()
            group='Head'
            if chain:
                drop=(1.603 if chain.startswith('Back') else 1.647)-c.y
                group=mix('Head',chain+'A',drop/.084) if drop<.084 else mix(chain+'A',chain+'B',(drop-.084)/.135)
            ring=[]
            for k in (0,1):
                uv=((tile%8+.016+k*.968)/8.,(tile//8+.007+t*.986)/2.)
                layer=.97 if fringe else .15+.35*level
                m.flow_normals.append((normal.x,-normal.z,normal.y))
                ring.append(m.point(c+width_dir*radius*(k*2-1),uv,(t,layer),group,shade))
            if j:m.connect(last,ring,False)
            last=ring

    from mathutils.bvhtree import BVHTree
    head=next(m for m in hero.meshes if m.name=='Features')
    # Guides are in the unposed space before the forward head carriage.
    def local(p):
        x,z,h=p
        if hero.male:return x/1.078,h+.021-.087,(.012-z)/1.09
        return x,h+.021,.012-z
    surface=BVHTree.FromPolygons([local(p) for p in head.xyz],head.faces)
    if hero.male:
        crop(surface,card,rng)
        shadow_groom(layers)
        return

    # Two temple, two side and two rear guides. Root and tip pivots are in
    # head space and are also used by the runtime capsule solver.
    for s,side in [(-1,'R'),(1,'L')]:
        for key,x,z in [('Temple',.082,-.079),('Side',.072,.022),('Back',.016,.094)]:
            root=key+side
            h=1.607 if key=='Back' else 1.638
            hero.bones[root+'A']=(hero.head((s*x,h,z)),'Head')
            hero.bones[root+'B']=(hero.head((s*x,h-.094,z)) ,root+'A')
    from waves import comb
    comb(card,surface,rng)
    shadow_groom(layers)


def shadow_groom(layers):
    """Estimate sky visibility from overlying fibres, in the relaxed groom.

    Deposit each segment proportional to area in a 4 mm voxel grid. A wide
    kernel softens the response across neighbouring locks. March through the
    comb in the direction of the bent normals and above, storing transmittance
    in vertex alpha. Keep this separate from the opacity bake in the atlas.
    """
    import numpy as np
    points=np.vstack([np.asarray(m.xyz) for m in layers])
    points=(points-points.min(axis=0))*250.+12.
    volume=np.zeros(np.ceil(points.max(axis=0)+13.).astype(int))
    offset=0
    for m,coverage in zip(layers,[1.,.55,.16]):
        quads=points[np.asarray(m.faces)+offset]
        a,b=quads[:,0:2].mean(1),quads[:,2:].mean(1)
        width=np.linalg.norm(quads[:,0]-quads[:,1],axis=1)
        density=coverage*width*np.linalg.norm(a-b,axis=1)
        for t in (.125,.375,.625,.875):
            np.add.at(volume,tuple(np.rint(a*(1.-t)+b*t).astype(int).T),density*.25)
        offset+=len(m.xyz)
    for _ in range(4):
        for axis in range(3):
            volume=(np.roll(volume,1,axis)+2*volume+np.roll(volume,-1,axis))*.25
    normals=np.vstack([np.asarray(m.flow_normals) for m in layers])
    occlusion=np.zeros(len(points))
    for step in (1.,2.,3.5,5.,7.,10.):
        for axis,weight in ((normals,.74),([0,0,1],.26)):
            indices=tuple(np.rint(points+step*np.asarray(axis)).astype(int).T)
            occlusion+=weight*volume[indices]
    light=.23+.77*np.exp(-.43*occlusion)
    offset=0
    for m in layers:
        m.opacity=dict(enumerate(light[offset:offset+len(m.xyz)]))
        offset+=len(m.xyz)


def crop(surface,card,rng):
    """Rowan. A whorl above the occiput, temples swept up, graduated nape.

    Raycast through an angular stencil to register each follicle on the
    finished sculpt. A finer daughter curve orbits some parent coils. The
    taper changes both the length and the turn radius near the boundary.
    """
    rand=rng.uniform
    centre=V((0.,1.614,-.013))
    up=V((0,1,0))
    for i in range(1976):
        a=i*2.399963+rand(-.014,.014)
        front=cos(a)
        # Front, corners of the forehead, sideburns, over the ear, nape.
        rim=1.62-.703*front-.09*abs(sin(a))**6+.044*cos(7*a)+.02*sin(13*a)
        u=acos(1.-(i+rand(.07,.93))/1976.*(1.-cos(rim)))
        axis=V((sin(a)*.078*sin(u),.109*cos(u),-front*.112*sin(u))).normalized()
        origin=surface.ray_cast(centre+axis*.18,-axis)[0]
        if origin is None:continue
        normal=(origin-centre)
        normal.x*=1.67
        normal.normalize()
        side=normal.cross(up).normalized()
        down=normal.cross(side)
        # Aim the crown away from the forehead. At the perimeter the
        # longer spirals rise out of shorter clipped roots.
        q=clamp((rim-u+.02)/.43)
        rise=q*q*(3.-2*q)
        radius=rand(.0048,.0091)*(.34+.66*rise)
        length=rand(.012,.026)*(.21+.79*rise)
        length*=1.+.14*sin(a*6.+u*3.4)+.13*sin(u*9.-a*5.)
        phase=rand(0,tau)
        twist=rand(5.3,9.3)*(-1. if rng.random()<.44 else 1.)
        sweep=.47*sin(4*a+u*4.7)+.33
        pitch=rand(-.4,.2)+.3-sin(u*1.42)*.68
        side_run=side*(sweep+.65*cos(phase))+down*(pitch+.43*sin(phase))
        base=i%5<3
        level=0 if base else 1
        # The longer exposed curls turn at a shallower angle. Keep
        # their final hook irregular against a light background.
        if base:length*=.79
        count=11 if base else 14
        def coil(turn,extra,count):
            path=[]
            for j in range(count):
                t=j/(count-1)
                arc=turn+t*twist
                r=radius*(.41+.59*sin(t*2.67))*clamp(t*4.)
                ring=side*cos(arc)+down*(.88*sin(arc))
                tip=length*(sin(t*2.35)*extra-.085)
                p=origin+normal*(tip+.28*r*sin(arc)) + t*length*side_run + r*ring
                path.append(p)
            return path
        width=radius*rand(1.34,1.92) if base else radius*rand(.36,.77)
        card(coil(phase,1.,count),width,side+normal*.46,level,level*4+rng.randrange(4))
        if i%4==1:
            card(coil(phase+.31,1.24,14),radius*.52,side+normal*.38,2,rng.randrange(8,12))
        if i%5==2:
            card(coil(phase-.29,1.48,16),rand(.0007,.0017),side+normal*.5,2,rng.randrange(12,16),fringe=True)

    # Trace a softer, receding edge on the actual brow. Sparse compact
    # hooks give way to individual hairs following the growth direction.
    for j in range(277):
        x=rand(-.06,.06)
        q=x/.06
        y=1.68+.0016*sin(x*146)+.0023*cos(x*98)-.016*abs(q)**4+rand(-.002,.012)
        hit=surface.ray_cast((x,y,-.18),(0.,0.,1.))[0]
        if hit is None:continue
        size=rand(.003,.007)
        phase=rand(0.,tau)
        p=[]
        for k in range(11):
            t=k/10.
            a=phase+5.3*t
            p.append(hit+size*V((q*.92*t+t*sin(a),2.6*t+t*cos(a),.096-1.14*sin(3.2*t)+t*t)))
        level=1 if j%4==0 else 2
        fine=j%3==1
        card(p,.00083 if fine else size*[1.5,.65,.45][level],(.95,.42,.23),
             2 if fine else level,(12 if fine else level*4)+rng.randrange(4),fringe=fine)
    for s in [-1,1]:
        for i in range(100):
            t=rand(0.,1.)
            y=1.618+rand(-.004,.032)+.017*t
            z=-.052+.024*t+rand(-.006,.006)
            hit=surface.ray_cast((s*.142,y,z),(-s,0.,0.))[0]
            if hit is None:continue
            run=rand(.008,.021)
            bend=rand(-.003,.003)
            path=[]
            for k in range(9):
                f=k/8
                path.append(hit+V((s*(.006*sin(f*2.9)-.001),f*run,.012*f+bend*sin(6*f))))
            card(path,rand(.002,.006),(.3,.23,1.),1,rng.randrange(4,8))
