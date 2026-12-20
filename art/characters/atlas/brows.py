"""Separate, removable facial-hair study. No makeup or painted brow texture."""
import bpy
import random
from mathutils.bvhtree import BVHTree
from math import sin,pi,exp
from mathutils import Vector

def groom(head,material,*,portrait=False):
    m=head.data
    tree=BVHTree.FromPolygons([v.co*1000-Vector((0,0,1600)) for v in m.vertices],
                              [f.vertices[:] for f in m.polygons])
    rng=random.Random(494)
    collection=bpy.data.collections.new('Optional brows and lashes')
    bpy.context.scene.collection.children.link(collection)
    def cast(x,z):
        return tree.ray_cast((x,167,z),(0,-1,0),64)[0]
    for sign in (-1,1):
        for region in ('Brow','Upper','Lower'):
            cr=bpy.data.curves.new(region,'CURVE')
            cr.dimensions='3D'
            cr.bevel_depth=.000053 if region=='Brow' else .000091 if region=="Upper" else .000068
            cr.bevel_resolution=0
            cr.resolution_u=2
            cr.materials.append(material)
            obj=bpy.data.objects.new(region+('.L' if sign>0 else '.R'),cr)
            collection.objects.link(obj)
            def strand(points):
                line=cr.splines.new('POLY')
                line.points.add(len(points)-1)
                size=rng.uniform(.78,1.21)
                for i,(p,co) in enumerate(zip(line.points,points)):
                    p.co=(*((co+Vector((0,0,1600)))*.001),1)
                    p.radius=size*(1.-.97*(i/(len(points)-1))**2)
            if region=='Brow':
                for j in range(610):
                    t=rng.random()**1.07
                    x=12.7+t*37.35+rng.uniform(-.82,.82)
                    spread=(1-t**2.4)*4.15
                    start=rng.uniform(-1.,.4)*spread
                    length=rng.uniform(3.4,6.4)
                    rise=length*(.91-.66*t)*rng.uniform(.7,1.2)
                    def line(a):
                        return 11.15+7.16*sin(2.09*a)-4.4*a**7+.36*sign*(1.-a)
                    if portrait:
                        # Comb the inner tufts upward, then sweep them
                        # across and down over the outer third of the arch.
                        start=start*.72+rng.gauss(0.,.49-.27*t)
                        length*=1.31
                        rise=rise*1.13-1.68*t-.47*start+rng.uniform(-.84,.96)
                        x+=.14+rng.gauss(0.,.66)*(1.-t)-2.4*t**3
                    pts=[]
                    for u in (0.,.22,.46,.68,.85,1.):
                        a=x+length*(.37+.57*t)*u
                        z=line((a-12.7)/40.5)+start+rise*u*(1.-.45*u)
                        if portrait:
                            z+=-.48-1.24*t+.45*sin(pi*u)*(1.-t)+.69*t*sin(j*3.91)
                        pt=cast(sign*a,z)
                        if pt is None:break
                        pt.y+=.41*sin(u*pi*.77)+.19*u-.063
                        if portrait:
                            pt.y+=.29*sin(pi*u)+.13*u
                        pts.append(pt)
                    if len(pts)==6:strand(pts)
                continue
            up=1 if region=='Upper' else -1
            count=108 if up>0 else 56
            if portrait:
                count=76 if up>0 else 40
            for j in range(count):
                t=(j+rng.random())/count
                x=sign*(22.2+23.7*t)
                z=-2.1+3.5*t
                if cast(x,z) is not None:continue
                lo,hi=0.,10.
                for _ in range(10):
                    mid=.5*(lo+hi)
                    if cast(x,z+up*mid) is None:lo=mid
                    else:hi=mid
                pos=cast(x,z+up*(hi+.31))
                if pos is None:continue
                reach=(7.3 if up>0 else 3.35)*rng.uniform(.69,1.1)*sin(.37+t*2.15)
                if portrait:
                    reach*=1.04 if up>0 else 1.32
                    pos.y+=.21 if up>0 else .45
                fan=(t-.28+rng.uniform(-.1,.1))*sign
                if portrait:
                    fan+=.13*sin(j*2.2)*sign
                strand([pos+Vector((u*fan*reach,u*reach*.82-.17,reach*(.93*u*u-.21*u if up>0 else -(.72 if portrait else .81)*u))) for u in (0,.25,.5,.75,1)])
