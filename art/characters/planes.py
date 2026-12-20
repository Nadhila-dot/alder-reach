"""Resting facial planes. Fit the moving lid and oral edges on the evaluated mesh."""
import numpy as np
from sculpt import fair, ramp


def shape(obj):
    m = obj.data
    skin = obj.name == 'Features'
    co = np.empty((len(m.vertices), 3), np.float32)
    m.vertices.foreach_get('co', co.ravel())
    p = co.astype(float)*1000.
    p[:,2] -= 1600.
    x,d,h = p.T.copy()
    a = abs(x)
    s = np.sign(x)
    def pad(cx,cy,w,r):
        return np.exp(-((a-cx)/w)**2-((h-cy)/r)**2)
    orbital = ramp(d,96,116)
    # Give the lower margin a longer, flatter sweep. Carry the
    # brow hairs with the supraorbital ridge.
    p[:,2] += orbital*(.67*pad(28,-6,10,3.9)+.59*pad(39,-4,8,4)
                        -.28*pad(33,6,12,4)-.36*pad(44,3,6,4)
                        -1.16*pad(21,-2,6,4)-1.24*pad(26,4,5,6))
    p[:,0] += orbital*s*(1.64*pad(20,-3,6,4)+.48*pad(43,1,7,5))
    p[:,1] += orbital*(.64*pad(32,-5,12,3)-1.81*pad(30,13,18,7))
    # Reduce the horizontal overhang between brow and tear duct.
    p[:,1] -= orbital*1.45*pad(21,11,13,8)
    p[:,2] += orbital*(.59*pad(36,18,12,6)-.96*pad(18,14,8,8))
    if skin:
        # Ease the angle behind the cheek. Keep the recessed band under
        # the ear but let the chin pad wrap back onto the jaw.
        jaw=ramp(d,8,38)*ramp(-h,45,82)*ramp(h,-119,-99)
        jaw*=np.maximum(ramp(a,15,34),ramp(-h,84,97)*ramp(d,77,101))
        fair(m,p,.82*jaw)
        p[:,0] += s*(4.8*pad(48,-77,15,17)+.76*pad(27,-93,12,10))*ramp(d,24,70)
        p[:,2] += ramp(d,53,96)*(1.3*pad(10,-106,8,6)-1.4*pad(0,-104,10,8)-2.11*pad(23,-93,14,9)-1.43*pad(37,-84,10,11))
        p[:,1] += ramp(d,86,116)*(.75*pad(20,-92,12,13)+1.22*pad(8,-99,12,8)+.3*pad(31,-64,13,22))
        p[:,1] += ramp(d,77,111)*(.9*pad(33,-26,13,19)+.9*pad(24,-41,13,16)-1.03*pad(43,-24,10,19))
        # Use a local signed distance field for the tip and both alae.
        # Project the existing loops onto the union, then carve the paired
        # nostrils from below. Keep the roots on the original bridge.
        nose = ramp(d,122,134)*ramp(20-a,0,6)*ramp(-h,24,32)*ramp(h,-54,-47)
        fair(m,p,.64*nose)
        use = nose>.002
        def field(q):
            x,y,z=q.T
            u=np.abs(x-.18)
            def join(a,b,k):
                return np.minimum(a,b)-np.maximum(k-abs(a-b),0.)**2/(4*k)
            def ell(i,j,k,w,r,t):
                return min(w,r,t)*(np.sqrt(((u-i)/w)**2+((y-j)/r)**2+((z-k)/t)**2)-1.)
            tip=ell(0,139.,-36.7,11.4,10.6,9.16)
            bridge=ell(0,132.9,-30,10.,13.5,13.)
            wing=ell(10,133.7,-38.7,6.65,7.95,7.8)
            septum=ell(0,137.7,-42.,4.3,6.1,5.8)
            surface=join(join(tip,bridge,2.),join(wing,septum,1.1),2.)
            cavity=ell(8.,140.1,-47.3,3.97,5.35,5.3)
            return -join(-surface,cavity,1.2)
        q=p[use].copy()
        for _ in range(7):
            g=np.column_stack([(field(q+v)-field(q-v))/.04 for v in np.eye(3)*.02])
            delta=field(q)[:,None]*g/np.maximum(.18,(g*g).sum(1)[:,None])
            q-=.8*delta/np.maximum(1.,np.linalg.norm(delta,axis=1)[:,None]/1.4)
        p[use]+=nose[use,None]*(q-p[use])
        fair(m,p,.11*nose)
        # Pinch the mouth corners, flatten the upper lip's inner shelf
        # and give the lower lip a single central cushion.
        lips = ramp(d,109,124)*ramp(29-a,0,10)
        p[:,2] += lips*(1.1*pad(2,-69,10,3.9)-.73*pad(10,-65,7,3)
                        -.86*pad(19,-67,6,5)-.78*pad(5,-58,5,4))
        p[:,1] += lips*(.98*pad(1,-60,6,4)-1.42*pad(6,-60,5,5)
                        -.24*pad(1,-74,8,5)-1.13*pad(13,-73,5,4)
                        +1.32*pad(19,-63,6,7))
        p[:,2] -= lips*.55*(h+66.7)*pad(16,-67,6,3)
        p[:,2] += lips*(.9*pad(19,-70,5,4)-.69*pad(17,-65,6,4))
        p[:,1] -= .83*lips*pad(4,-63,8,3)
        fair(m,p,.21*jaw)
        # Close the sides of the mouth over the lateral incisors.
        # Jaw influence distinguishes the folded inner and outer lips.
        groups = obj.vertex_groups
        weight = np.zeros(len(p))
        jaw_id = groups['Jaw'].index
        for i in np.flatnonzero((lips>.0)&(abs(h+67)<15)):
            weight[i] = sum(g.weight for g in m.vertices[i].groups if g.group==jaw_id)
        lower = ramp(weight,.28,.76)
        p[:,2] += lips*(1.53*lower*pad(12,-69,6,4)-.72*pad(19,-66,4,4))
        p[:,2] -= lips*.58*pad(4,-64,6,3)*(1.-lower)
        p[:,1] += lips*(1.09*pad(8,-75,6,3)-1.17*pad(18,-68,6,3))
        # Feather the lower orbit into the malar plane.
        p[:,1] += orbital*(.86*pad(28,-13,12,4)-.41*pad(33,-9,11,2))
        # Fit the lateral cheek separately from the oblique lip plane.
        p[:,0] += s*(1.0*pad(47,-83,10,8)+.48*pad(54,-60,10,8)-.57*pad(51,-71,8,6))*ramp(d,15,47)*ramp(91-d,0,16)
        p[:,0] -= s*(1.89*pad(30,-68,12,23)+1.44*pad(25,-88,9,9))*ramp(d,86,110)
        p[:,1] += ramp(d,99,117)*(.82*pad(6,-99,12,6)-.71*pad(4,-77,10,7))
        p[:,2] += lips*(.91*pad(19,-67,5,6)-.26*pad(9,-63,7,4))
        p[:,1] += orbital*(.47*pad(44,-35,12,9)-.66*pad(14,-74,8,5))
        p[:,2] += lips*(.58*pad(9,-69,9,3.5)+.64*pad(9,-61,7,5))
        p[:,0] += s*ramp(d,25,52)*ramp(88-d,0,15)*.43*pad(53,-66,9,11)
        p[:,2] -= ramp(d,84,110)*(1.15*pad(15,-99,8,11)-.51*pad(1,-105,9,6))
        p[:,1] += orbital*(1.11*pad(1,-52,5,2.8)-.61*pad(3,-34,7,6))
        # Rotate the wet edge back under the fuller upper lip. Leave
        # enough height through the centre for the two incisors.
        p[:,2] -= lips*(.54*(1.-lower)*pad(2,-64,6,2.9)-.49*lower*pad(1,-69,7,3))
        p[:,1] += lips*(.26*(1.-lower)*pad(4,-64,7,3)-.37*lower*pad(3,-69,6,2.2))
        p[:,2] += lips*(.5*lower*pad(13,-69,5,3)-.41*(1.-lower)*pad(15,-66,6,3))
        p[:,2] -= lips*.46*pad(18,-65,5,3)
        p[:,1] += orbital*(.65*pad(0,19,9,7)+.19*pad(41,-26,9,10))
        p[:,2] -= ramp(d,82,113)*.55*pad(14,-97,11,11)
        # Roll the lower lip under itself at the sides so its top
        # edge clears the incisors in profile.
        p[:,1] -= lips*lower*2.54*pad(8,-67.5,4.2,2.6)
        p[:,2] -= lips*(.74*lower*pad(8,-67,4,2.6)+.4*(1.-lower)*pad(3,-65,5,2))
        p[:,2] -= lips*.37*pad(21,-67,4,4)
        # Tuck the inside of the lower rim behind the oral opening.
        # The lateral contact point is visible past the central pad in profile.
        p[:,1] -= lips*(lower*(2.16*pad(11,-67,4.3,2.3)+1.06*pad(3,-68,5,1.9))
                        +(1.-lower)*(.94*pad(3,-63,7,3)+.76*pad(12,-65,4,2)))
        p[:,2] += lips*(-.43*(1.-lower)*pad(3,-65,7,2)-.81*lower*pad(11,-67,3.6,1.45))
        # Blend the lateral jaw into the chin pad and round its lower corners.
        p[:,2] -= ramp(d,63,108)*(1.57*pad(24,-97,10,9)+.64*pad(15,-104,8,7))
        p[:,0] += s*ramp(d,61,112)*.94*pad(24,-94,10,10)
        # Keep the lower lid level at the tear duct, narrowing the outer aperture.
        p[:,2] += orbital*(.48*pad(21,-4,5,4)-.72*pad(38,4,7,4)+.57*pad(34,-6,7,4))
        p[:,1] += orbital*(.67*pad(31,-8,9,1.9)-.52*pad(30,-10.5,10,1.6))
        # Lower the commissure and taper the opening towards it.
        p[:,2] += lips*(1.04*lower*pad(14,-67,4.3,2.6)-.97*pad(21,-66,4,5))
        p[:,1] += lips*(.37*lower*pad(7,-74,8,4)+.74*(1.-lower)*pad(8,-62,6,3))
        # The oral lining has its own island on the donor atlas. It
        # crosses the dental arch when the jaw opens. Recess only the
        # lining so the exposed vermilion keeps its contact points.
        lining = np.zeros(len(p))
        chart = m.uv_layers[0].data
        for loop in m.loops:
            i = loop.vertex_index
            if a[i] < 21 and -81 < h[i] < -54 and d[i] > 105:
                u,v = chart[loop.index].uv
                if .01 < u < .046 and .22 < v < .29:
                    lining[i] = 1.
        p[:,1] -= lining*ramp(d,108,122)*ramp(20-a,0,8)*ramp(-h,54,63)*ramp(h,-81,-73)*6.4
    p[:,2] += 1600.
    m.vertices.foreach_set('co',np.asarray(p*.001,dtype=np.float32).ravel())
    m.update()


def lashes(skin, detail):
    """Sample the evaluated orbital margin and interpolate the skin binding."""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    from math import sin, pi
    import bmesh
    import random

    rng = random.Random(271)
    m = skin.data
    m.calc_loop_triangles()
    tris = [t.vertices[:] for t in m.loop_triangles]
    coords = [v.co*1000-Vector((0,0,1600)) for v in m.vertices]
    tree = BVHTree.FromPolygons(coords,tris,all_triangles=True)
    groups = {}
    for source in skin.vertex_groups:
        if source.name.startswith(('Head','Lid','Lower','Brow','Cheek')):
            target = detail.vertex_groups.get(source.name) or detail.vertex_groups.new(name=source.name)
            groups[source.index] = target.index

    def anchor(x, up):
        # Cast through the aperture first, then move outwards to the
        # first strip of skin. Inset by a fraction of a millimetre.
        def hit(z):
            return tree.ray_cast((x,155.,z),(0.,-1.,0.),51.)
        start = (abs(x)-32.)*.14
        if hit(start)[0] is not None:
            return None
        lo,hi=0.,10.
        for _ in range(10):
            mid=(hi+lo)*.5
            if hit(start+mid*up)[0] is None:
                lo=mid
            else:
                hi=mid
        pos,_,f,_=hit(start+(hi+.36)*up)
        if f is None:
            return None
        tri=tris[f]
        a,b,c=[coords[i] for i in tri]
        areas=[(b-pos).cross(c-pos).length,(c-pos).cross(a-pos).length,
               (a-pos).cross(b-pos).length]
        weights={}
        for i,area in zip(tri,areas):
            for g in m.vertices[i].groups:
                if g.group in groups:
                    j=groups[g.group]
                    weights[j]=weights.get(j,0.)+g.weight*area
        total=sum(weights.values())
        if total < 1.e-6:
            return None
        return pos,{i:w/total for i,w in weights.items() if w>0}

    bm=bmesh.new()
    bm.from_mesh(detail.data)
    bind=bm.verts.layers.deform.verify()
    dye=bm.loops.layers.color['Dye']
    for sign in (-1,1):
        for up,count in [(1,54),(-1,27)]:
            for k in range(count):
                t=(k+rng.uniform(.1,.9))/count
                root=anchor(sign*(22.9+21.8*t),up)
                if root is None:
                    continue
                pos,weights=root
                top=up>0
                if top:
                    # Some rays at the upper fold meet a stationary
                    # part of the socket. Transfer those roots onto the
                    # moving edge using the 15.4 mm full blink travel.
                    lid=detail.vertex_groups['Lid'+('L' if sign>0 else 'R')].index
                    head=detail.vertex_groups['Head'].index
                    offset=abs(pos.x)-32.
                    closed=-5.61+.019*offset*offset+.079*offset
                    drive=np.clip((pos.z-closed)/15.4,.08,.86)
                    weights={lid:drive,head:1.-drive}
                length=(6.5 if top else 2.65)*rng.uniform(.66,1.14)*sin(.28+2.34*t)
                radius=(.154 if top else .105)*rng.uniform(.68,1.12)
                fan=sign*(t-.24+rng.uniform(-.13,.13))
                # Root embedded in the rim, curved towards the tip.
                for n,(u,r) in enumerate([(0.,1.),(.36,.93),(.73,.57),(1.,.09)]):
                    dz=.56*u*u-.13*u if top else -.83*u
                    cen=pos+Vector((length*u*fan,length*.84*u-.19,dz*length))
                    v=Vector((1.,-fan,0.)).normalized()
                    w=Vector((fan,.84,dz)).cross(v).normalized()
                    ring=[]
                    for radial in (v,-.5*v+.866*w,-.5*v-.866*w):
                        point=cen+radius*r*radial
                        vert=bm.verts.new((point.x*.001,point.y*.001,1.6+point.z*.001))
                        if top:
                            # The tip rolls down as the lid closes.
                            roll=min(.98,drive+.045*length*u)
                            weights={lid:roll,head:1.-roll}
                        for j,value in weights.items():
                            vert[bind][j]=value
                        ring.append(vert)
                    if n:
                        for j in range(3):
                            face=bm.faces.new([last[j-1],last[j],ring[j],ring[j-1]])
                            face.smooth=True
                            for loop in face.loops:
                                loop[dye]=(.158,.095,.068,1.) if top else (.237,.151,.107,1.)
                    last=ring
    bm.to_mesh(detail.data)
    bm.free()
    detail.data.update()
