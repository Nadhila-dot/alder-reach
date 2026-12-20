"""Character-specific facial sculpts and articulation on a common edge layout."""
from math import exp, sin, cos, pi
import random
import math
from studio import Skin, clamp, mix, pigment, spline

def pinna(detail,side,male):
    """Sculpt a folded ear plate with a rolled rim and a recessed bowl.

    Coordinates run from the root of the helix around the free edge in
    millimetres. The lobe wraps back to the original jaw attachment.
    """
    # Local axes are distance behind the nose and height above 1.60 m.
    border=[(-34,7),(-34,19),(-30,28),(-22,33),(-12,32),(-5,27),
            (-3,18),(-5,6),(-10,-7),(-13,-16),(-16,-25),(-22,-29),
            (-28,-27),(-31,-19),(-30,-11),(-35,-5)]
    outline=spline(border[-1:]+border+border[:2],3)[3:-4]
    centre=(-20,3)
    # At a side view the two crura form a Y around the triangular fossa.
    def ridge(points,r):
        segments=[]
        route=spline(points,2)
        for (a,b),(c,d) in zip(route,route[1:]):
            u,v=c-a,d-b
            segments.append((a,b,u,v,1./(u*u+v*v)))
        def falloff(z,h):
            best=1000.
            for a,b,u,v,inv in segments:
                t=clamp(((z-a)*u+(h-b)*v)*inv)
                best=min(best,(z-a-t*u)**2+(h-b-t*v)**2)
            return exp(-best/(r*r))
        return falloff
    roll=ridge([(-33,8),(-26,12),(-23,14)],2.)
    fold=ridge([(-21,-10),(-15,-4),(-13,5),(-15,12),(-20,16),(-26,17)],2.7)
    upper=ridge([(-16,10),(-15,16),(-17,22),(-21,25)],2.1)
    tragus=ridge([(-32,0),(-29,-1),(-29,-6)],2.9)
    canal=ridge([(-26,2),(-24,-4)],3.7)
    def knot(z,h,r,back=0.):
        helix=exp(-((r-.885)/.106)**2)*clamp((h+20)/26.)
        cartilage=roll(z,h)+fold(z,h)+upper(z,h)+tragus(z,h)
        hollow=canal(z,h)
        valley=exp(-((r-.69)/.14)**2)*clamp((h+17.)/21.)
        lobe=exp(-((h+21.)/9.)**2-((z+22.)/8.)**2)
        x=77.1+.31*(z+20)+.049*h+5.1*helix+3.9*cartilage
        x+=1.2*lobe-1.9*valley-3.7*hollow-3.7*r**7
        if not male:
            # The upper rim tips back into the hair, the lobe meets the neck.
            x-=1.6+2.7*clamp((h-2.)/21.)
            x+=.83*fold(z,h)+.68*helix-.52*valley
            # Round the intersection of the two crura under the helix.
            x-=max(0.,x-77.2)*.91
            z+=(z+21.)*.13
            h=.916*h-1.32
            z+=2.3*clamp((h-1.)/21.)
        x-=back
        redness=.16*hollow+.08*valley+.048*helix
        tint=.87+.15*helix+.1*cartilage-.64*hollow-.23*valley-.026*back
        if not male:
            tint=.34+.66*tint-.13*hollow
        pigment=(.147,.053,.032) if male else (.313,.135,.09)
        colour=tuple(value*tint*(1.-redness*(i>0)) for i,value in enumerate(pigment))
        return detail.point((side*.001*x,1.6+.001*(h+.82*side),.001*z),colour=colour)
    middle=knot(*centre,0.)
    # Keep the outer rim tangent continuous as it rolls under the ear.
    for j in range(1,17):
        r=min(1.,j/14.)
        scale=r if j<=14 else (1.014 if j==15 else .84)
        row=[knot(centre[0]+(z-centre[0])*scale,centre[1]+(h-centre[1])*scale,
                  r,(0.,3.6,15.)[max(0,j-14)]) for z,h in outline]
        if side<0:row.reverse()
        if j==1:
            for i,index in enumerate(row):detail.faces.append((middle,row[i-1],index))
        elif male:detail.connect(row,last)
        else:detail.connect(last,row)
        last=row
    if not male:
        detail.oval((side*.0761,1.58+side*.00082,-.023),(.0027,.0028,.0028),'b68a52')
        detail.oval((side*.078,1.5808+side*.00082,-.0238),(.001,.00085,.00076),'ead6a7')


def heads(hero,source):
    coords,tris,uv,weights,kinds,_,_=source
    man=hero.male
    def sculpt(x,h,z):
        # Brush falloffs over the neutral face, dimensioned in mm.
        x,y,d=x*1000,(h-1.62)*1000,-z*1000
        s=1 if x>0 else -1
        a=abs(x)
        def g(cx,cy,w,r):return exp(-((a-cx)/w)**2-((y-cy)/r)**2)
        if not man:
            # Retain the source silhouette, with separate malar, alar and
            # orbicularis volumes. Follow these offsets on the globe and lashes.
            d+=1.48*g(39,-21,21,12)+1.12*g(26,15,19,7)
            d-=.67*g(28,10,20,3)+.62*g(34,-13,17,4)
            d+=1.16*g(31,-8,13,4)+1.21*g(12,-39,5,5)
            d-=1.48*g(7,-43,3.1,2.6)+1.16*g(16,-47,4,8)
            # Separate the nasal sill and the philtrum from the muzzle.
            d+=.98*g(0,-43,3,4)+.77*g(4,-54,2.8,6)-.69*g(0,-54,2.4,6)
            d-=1.13*g(21,-57,5,14)+.74*g(23,-68,5,6)
            d+=1.72*g(0,-70,16,5)+.91*g(6,-63,11,4)-.98*g(0,-80,14,4)
            x+=s*(1.1*g(46,-29,22,17)-2.69*g(34,-86,26,25))
            y+=s*.87*g(35,18,25,13)+(.87+s*.95)*g(21,-68,8,7)
            return x/1000,1.62+y/1000,-d/1000
        jaw=g(41,-78,37,39)
        nose=g(0,-32,15,26)
        cheek=g(40,-22,23,14)
        eye=g(33,0,24,17)
        brow=g(35,17,31,9)
        lip=g(0,-68,24,13)
        # Move soft tissue, socket and globe together. The jaw, bridge and
        # chin intentionally differ in silhouette, including in profile.
        x+=(x-33*s)*eye*(-.05 if man else -.015)
        y-=y*eye*.038
        d+=cheek*(3.3 if man else 2.7)+brow*(3.8 if man else 1.6)-lip*.9
        # The soft roll at the lower orbit breaks the lid into the cheek.
        d+=1.35*g(32,-9,19,4)-1.28*g(31,-15,13,3)
        d-=1.28*g(32,11,16,2.7)
        d-=1.43*g(20,-54,4,13)+1.15*g(0,-82,17,3)
        d-=2.1*g(7,-43,3,3)
        d+=1.16*g(10,-39,5,5)+1.54*g(1,-69,16,5)
        d+=1.23*g(4,-55,1.8,7)-.74*g(0,-55,1.6,6)
        x+=.063*lip*x
        x+=s*g(16,-96,14,17)*(2 if man else 3.3)
        y+=.78*g(22,-68,6,6)
        # Ease the uneven lip line through the midline. A sign flip here
        # creates a notch two millimetres deep between neighbouring loops.
        y+=s*.9*brow-1.4*cheek+.72*x/(x*x+100.)**.5*lip
        x+=s*(6.5*jaw+2.2*cheek)+x*.28*nose-2.1*nose+x*.04*lip
        d+=4.1*g(0,-104,29,19)+1.6*nose+2.7*lip
        y-=g(0,-100,59,28)*3.1
        # Blend the open neck into the continuous throat below the chin.
        sink=clamp((-y-97)/28)*clamp((98-d)/22)
        return x/1000*(1.+.065*sink),1.62+y/1000,-d/1000

    def bone(n,p,parent='Head'):hero.bones[n]=(hero.head(p),parent)
    bone('Jaw',(0,1.577,-.020))
    for s,side in [(-1,'R'),(1,'L')]:
        bone('Eye'+side,(s*.033,1.621,-.088))
        bone('Lid'+side,(s*.033,1.621,-.105))
        bone('Lower'+side,(s*.033,1.615,-.105))
        bone('Brow'+side,(s*.033,1.639,-.11))
        bone('Cheek'+side,(s*.042,1.597,-.106))
        bone('Smile'+side,(s*.021,1.552,-.109))

    def muscles(p,group):
        x,h,z=p
        side='L' if x>=0 else 'R'
        if h<1.505:return mix('Neck','Head',(h-1.459)/.043)
        if -z<.058:return {'Head':1.}
        a=abs(x)
        def radius(w,y,u,v):return exp(-((a-w)/u)**2-((h-y)/v)**2)
        w={joint:f for joint,f in group.items() if joint.startswith(('Lid','Lower'))}
        if not w:
            w={'Brow'+side:.82*radius(.033,1.64,.024,.009),
               'Cheek'+side:.71*radius(.037,1.599,.019,.013),
               'Smile'+side:.84*radius(.021,1.553,.013,.011),
               'Jaw':clamp((1.5528-h)/.0015)*clamp((.041-a)/.027)}
        total=max(1.,sum(w.values()))
        w['Head']=1.-sum(w.values())/total
        return {j:f/total for j,f in w.items() if f>.0001}

    skin=Skin(hero,'Features','Complexion' if man else 'Original')
    eyes=Skin(hero,'Eyes','Iris')
    detail=Skin(hero,'Expression','Detail')
    for m in (skin,eyes,detail):m.scale=hero.face_space
    lookup={}
    for tri in tris:
        kind=kinds[tri[0]]
        throat=kind=='Torso' and min(coords[i][1] for i in tri)>1.391 and max(abs(coords[i][0]) for i in tri)<.143
        if not throat and kind not in ('Iris','Portrait'):continue
        # Eyes, inside of mouth and lash edge islands have separate atlas islands.
        u,v=uv[tri[0]]
        mouth=kind=='Portrait' and (u<.063 or (.199<u<.326 and .60<v<.742))
        lid=kind=='Portrait' and .33<u<.43 and .281<v<.443
        m=eyes if kind=='Iris' else (detail if mouth or lid else skin)
        # 00amza's portrait, earlobes, eyes, oral cavity and throat retain
        # all original UV islands. Weld by position, split only UV corners.
        if not man:m=eyes if kind=='Iris' else skin
        ids=[]
        for index in tri[::-1]:
            p=coords[index]
            x,h,z=p
            key=(m,tuple(round(i,6) for i in p))
            if key not in lookup:
                q=sculpt(*p)
                group=weights[index]
                colour=(1.,1.,1.)
                tex=(.5+x/.20,(h-1.44)/.32 if h>1.52 or z<-.078 else .046)
                extra=(.5,.5)
                if kind=='Iris':
                    dx=x-(.0328 if x>0 else -.0328)
                    dy=h-(1.6211 if x>0 else 1.6222)
                    size=.01285 if man else .01305
                    # Continuous tear film over the iris. Ease the corneal
                    # apex into the sclera without moving the limbal edge.
                    cap=clamp(1.-(dx*dx+dy*dy)/(.0068**2))
                    q=(q[0],q[1],q[2]-.00073*cap*cap)
                    extra=(.5+dx/size,.5+dy/size)
                    colour=pigment('684732' if man else '81a177')
                elif mouth:
                    group={'Jaw':1.} if h<1.553 else {'Head':1.}
                    colour=pigment('421e23')
                elif lid:
                    group=muscles(p,group)
                    colour=pigment('29191b')
                else:
                    group=muscles(p,group)
                    # The lower lip folds up behind the upper lip. Follow its
                    # actual inner loop above the mouth line when the jaw opens.
                    if index in (4450,4455,4457,4482,4485,4902,4903,4905,4906,4932,4933,4934):
                        group=mix('Head','Jaw',clamp((.021-abs(x))/.01))
                    # Make isolated UVs at ears, away from the cheek paint.
                    if z>-.047 or h<1.51:
                        tex=(.008+.005*sin(x*175),(h-1.44)/.32)
                    elif abs(x)>.06:
                        # Extend U round the masseter rather than dragging a
                        # single line of freckles down the side of the jaw.
                        tex=(.5+(x+(.011 if x>0 else -.011)*clamp((z+.091)/.04))/.20,tex[1])
                    # Pigment on the vermilion border and nostrils.
                    bias=abs(x)/.025
                    lip=clamp((.0092*(1.-bias*bias)-abs(h-1.552))/.0028)*clamp((-z-.099)/.01)
                    nostril=exp(-((abs(x)-.008)/.004)**2-((h-1.578)/.003)**2)*clamp((-z-.111)/.009)
                    colour=(1.-.68*nostril,.999-.125*lip-.78*nostril,.999-.074*lip-.72*nostril)
                if not man and kind!='Iris':
                    extra=(.5+x/.2,(h-1.44)/.32)
                    if mouth:group={'Jaw':1.} if h<1.553 else {'Head':1.}
                    if throat:group=mix('Chest','Neck',(h-1.41)/.055)
                    if throat or lid or mouth:colour=(1.,1.,1.)
                elif m==skin and (z>-.047 or h<1.51):
                    extra=(0.,0.)
                    tex=(.5+x/.20,(h-1.44)/.32)
                    colour=(1.,1.,1.)
                lookup[key]=m.point(q,tex,extra,group,colour)
            ids.append(lookup[key])
        if len(set(ids))==3:
            m.faces.append(ids)
            if not man:m.corner_uv.append([(u,1.-v) for u,v in uv[tri[::-1]]])

    # The original forehead stops above the brow. Continue its boundary
    # into the part without moving facial landmarks or stretching the eyes.
    edge=[4728,4727,4783,4804,4843,4775,4774,4802,4803,5303,5304,5306,5357,5336,5312,5208]
    last=[lookup[(skin,tuple(round(i,6) for i in coords[j]))] for j in edge]
    previous=[(uv[i][0],1.-uv[i][1]) for i in edge]
    for k in range(1,6):
        t=k/5.
        strip=[]
        tex=[]
        for index in edge:
            x,h,z=coords[index]
            u,v=uv[index]
            y=h+t*(.056-.015*abs(x)/.07)
            depth=z+(.034 if man else .038)*t*t
            x=x*(1.-.18*t*t)+.003*sin(x*73)*t
            fade=clamp((y-1.674+.005*sin(219*x)+.029*(x/.064)**2)/.017) if man else clamp((t-.24)*2.3)
            fade=fade**2*(3.-2.*fade)
            dye=tuple(1.+(c-1.)*fade for c in (.061,.045,.038))
            strip.append(skin.point((x,y,depth),(.5+x/.2,(y-1.44)/.32),(.5+x/.2,(y-1.44)/.32),'Head',dye))
            tex.append((u,1.-v+.024*t))
        skin.connect(last,strip,False)
        if not man:
            skin.corner_uv.extend((previous[i-1],tex[i-1],tex[i],previous[i]) for i in range(1,len(edge)))
        previous=tex
        last=strip

    # The source ends behind the ears. Stitch the nape to the original
    # unequal borders, sharing the throat's normals, weights and pigment.
    crown=last[8]
    extension=len(skin.faces)
    left=[8842,7905,7906,7902,8874,8875,2569,2567,2570,2595,2598,
          5028,5261,5078,5074,5186,5065,5050]
    right=[7598,2730,2548,2551,2555,2542,2544,2693,2711,2660]
    def vertex(k):
        return lookup[(skin,tuple(round(v,6) for v in coords[k]))]
    a=b=0
    previous=None
    while True:
        lo,hi=left[a],right[b]
        x1,h1,z1=coords[lo]
        x2,h2,z2=coords[hi]
        row=[vertex(lo)]
        for i in range(1,12):
            t=i/12.
            angle=t*pi
            h=h1+(h2-h1)*t
            x=(x1+x2)*.5+(x1-x2)*.5*cos(angle)
            x*=1.-.19*sin(angle)**.6*clamp((h-1.491)/.057)
            depth=.046+.024*clamp((h-1.473)/.105)
            z=z1+(z2-z1)*t+(depth-z1-(z2-z1)*t)*sin(angle)
            dye=1.-.52*clamp((h-1.53+.009*sin(angle))/.051)*clamp((z+.011)/.032)
            row.append(skin.point((x,h,z),(.008,.14),(0.,0.),
                mix('Neck','Head',(h-1.459)/.043),(.9*dye,.89*dye,.86*dye)))
        row.append(vertex(hi))
        if not previous:
            # Continue below the rib collar so turning the neck cannot
            # uncover a horizontal edge at the back.
            previous=[]
            for i in range(13):
                angle=pi*i/12.
                previous.append(skin.point((.055*cos(angle),1.424,.012+.031*sin(angle)),
                    (.008,.14),(0.,0.),'Chest',(.83,.82,.79)))
        if previous:
            for i in range(12):
                face=list(dict.fromkeys((previous[i],row[i],row[i+1],previous[i+1])))
                if len(face)>=3:skin.faces.append(face)
        previous=row
        if a==len(left)-1 and b==len(right)-1:break
        l=coords[left[a+1]][1] if a<len(left)-1 else 9.
        r=coords[right[b+1]][1] if b<len(right)-1 else 9.
        if l<r+.004:a+=1
        if r<l+.004:b+=1

    # Grow the occiput directly from the open boundary. All rows share
    # vertices with the pinna, nape and forehead, so the scalp has one
    # continuous normal field even in clay. Keep the ear folds at the rim.
    from mathutils import Vector
    borders=set()
    for face in skin.faces:
        for a,b in zip(face,face[1:]+face[:1]):
            if (b,a) in borders:borders.remove((b,a))
            else:borders.add((a,b))
    neighbours={a:b for a,b in borders}
    rim=[crown]
    while neighbours[rim[-1]]!=crown:
        rim.append(neighbours[rim[-1]])
        assert len(rim)<140
    assert min(skin.xyz[i][2] for i in rim)>1.51 and len(rim)>35
    def unscale(idx):
        x,z,h=skin.xyz[idx]
        if man:x,z,h=x/1.078,z/1.09,h-.087
        return Vector((x,h,-z))
    def ring_point(p):
        x,h,z=p
        line=1.526+.098*clamp((-z+.056)/.138)+.018*clamp(abs(x)/.068)
        fade=clamp((h-line+.004*sin(106*x))/.023)
        pigment=1.-.83*fade
        return skin.point(p,(.008,.14),(0.,0.),'Head',(pigment,pigment,pigment))
    center=Vector((0.,1.614,-.013))
    radii=Vector((.075,.109,.101))
    pole=Vector((0.,.39,.921)).normalized()
    def ball(v):return center+Vector([x*r for x,r in zip(v,radii)])
    arcs=[]
    for i in rim:
        p=unscale(i)
        axis=Vector([x/r for x,r in zip(p-center,radii)]).normalized()
        arcs.append((p,axis))
    scalp_start=len(skin.xyz)
    last=rim
    for j in range(1,13):
        t=j/13.
        row=[]
        for p,v in arcs:
            shell=ball(v.slerp(pole,t))
            row.append(ring_point(shell+(p-ball(v))*(1.-t)**9))
        skin.connect(last,row)
        last=row
    cap=ring_point(ball(pole))
    for i in range(len(last)):skin.faces.append((last[i],last[i-1],cap))
    # Relax the radial spacing over the temple, preserving the helix and
    # orbital boundary. A smaller move normal to the surface keeps volume.
    graph={i:set() for i in list(range(scalp_start,cap))+rim if unscale(i).y>1.637 or i>=scalp_start}
    for face in skin.faces:
        for i,v in enumerate(face):
            if v in graph:graph[v].update((face[i-1],face[(i+1)%len(face)]))
    for _ in range(7):
        changes={}
        for i,ids in graph.items():
            mean=sum((unscale(j) for j in ids),Vector())/len(ids)
            current=unscale(i)
            delta=mean-current
            axis=(current-center).normalized()
            changes[i]=hero.face_space(current+.57*delta-.26*axis*delta.dot(axis))
        for i,point in changes.items():skin.xyz[i]=point
    if not man:
        # Reserved UV island selects a bare neck base in the skin shader.
        for face in skin.faces[extension:]:skin.corner_uv.append([(-1.,-1.)]*len(face))
    # Lids, brows and ears have their own relief. Follow the surface of the sculpt.
    from mathutils.bvhtree import BVHTree
    bvh=BVHTree.FromPolygons(skin.xyz,skin.faces)
    rng=random.Random(239)
    for s,side in [(-1,'R'),(1,'L')]:
        def surface(a,h,offset):
            x,z,y=hero.face_space((a*s,h,0))
            hit=bvh.ray_cast((x,.21,y),(0,-1,0))[0]
            return (a*s,h,-offset-(hit.y/(1.09 if man else 1.) if hit else .102))
        detail.group='Brow'+side
        # The diffuse bed is painted into the brow. Add only the leading
        # fibres above it so the edge is soft at gameplay distance.
        for j in range(144 if man else 142):
            t=rng.uniform(.04,.94)
            if s>0 and man and .49<t<.598:continue
            h=1.6375+.004*sin(t*2.67)+.0013*t-.0071*t**5+.001*s+(.0 if man else .0012+.0017*sin(t*3.55))
            x=.011+(.046 if man else .042)*t
            root=h-.0041*rng.random()
            lift=(.0016+.0042*(1.-t))*rng.uniform(.62,1.15)
            run=(.0018+.004*t)*rng.uniform(.68,1.2)
            if not man:
                # Fine strokes almost tangent to the skin. Keep the slope
                # low at the outer ends, where the arch turns down.
                root+=.00021-.00042*t-.0016*(1.-t)**3
                lift*=.78
                run*=1.09
            a=surface(x,root,.0004)
            b=surface(x+run*.42,root+.67*lift,.00072)
            c=surface(x+run,root+lift-.0033*t**3,.00049)
            # The pigment map supplies the dense brow. Keep only the longer
            # guards in the mesh so individual subpixel facets do not flash.
            if not man and (j%2 or lift<.0014):continue
            radii=[.000115,.000105,.000018] if man else [.000104,.000077,.000013]
            detail.seam([a,b,c],radii,'251e18' if man else '38271e',3,steps=1)
        if not man:
            # Finch's lash roots are fitted on the evaluated skin.
            detail.group='Head'
            pinna(detail,s,man)
            continue
        # Lash ridge follows the actual blink falloff along the upper lid.
        strip=[(.0176,1.6196,.1055,.045),(.0246,1.624,.1067,.56),
               (.0331,1.6265,.1079,.86),(.0407,1.6266,.1056,.82),
               (.047,1.6237,.1021,.51),(.0501,1.621,.0995,.11)]
        path=spline(strip,5)
        prev=None
        for j,(x,y,d,w) in enumerate(path):
            t=j/(len(path)-1)
            w=clamp(w)
            detail.group=mix('Head','Lid'+side,w)
            q=sculpt(x*s,y+(.00045 if s<0 else 0),-d-.00038)
            radius=.00022+.00052*sin(pi*t)
            if prev:
                detail.seam([prev,q],radius,'392721',5,steps=1)
            if j>3:
                x0,h0,z0=q
                l=rng.uniform(.0024,.0058)*sin(pi*t*.87)
                detail.seam([q,(x0+s*l*.45,h0-.00028,z0-l*.68),
                                (x0+s*l*.9,h0+l*.27,z0-l)],
                                [.00016,.00011,.000025],'32231f',3,steps=1)
            prev=q
        detail.group='Head'
        pinna(detail,s,man)
        # Lower lid meniscus, weighted to the same curve as the blinking lid.
        lower=spline([(.018,1.6195,-.105),(.025,1.6165,-.107),(.034,1.6156,-.108),
                      (.043,1.617,-.104),(.049,1.621,-.099)],4)
        detail.group=mix('Head','Lower'+side,.67)
        detail.seam([sculpt(s*x,h,z) for x,h,z in lower],.00032,'804634',5,steps=1)
        # Short, sparse lower lashes emerge from below the wet margin.
        for j,(x,h,z) in enumerate(lower[4:-1]):
            length=.00095+.0011*sin(pi*j/12.)*(.66+.34*sin(1.8*j))
            start=sculpt(s*x,h-.00031,z-.00025)
            end=sculpt(s*(x+.53*length),h-.72*length,z-length)
            detail.seam([start,end],[.00011,.000019],'46302a',3,steps=1)
        detail.group='Head'
        if man:
            # Individual beard growth along mandible and moustache.
            for _ in range(540):
                x=rng.uniform(.002,.063)
                y=rng.uniform(1.514,1.573)
                if y>1.55+.46*x and (x>.024 or y>1.567):continue
                if abs(y-1.552)<.009 and x<.024:continue
                p=surface(x,y,.00015)
                if p[2]>-.063 or abs(p[2]+.10215)<.00001:continue
                detail.group=muscles(p,{'Head':1.})
                detail.seam([p,(p[0]+s*rng.uniform(-.001,.002),y-rng.uniform(.0009,.0033),p[2]-.001)],
                            [.00014,.00002],'2d1f1a',3,steps=1)
    if man:
        detail.group={'Jaw':.46,'Head':.54}
        detail.oval((0,1.551,-.103),(.023,.012,.006),'2b1013',20)
    # Rowan's fixed upper crowns. Finch's upper and lower arches are
    # fitted in final coordinates after the cheek and lip sculpt.
    if man:
        detail.group='Head'
        for s in [-1,1]:
            for x,depth,w,edge in [(3.58,115.63,3.48,-67.39),
                                   (10.06,114.49,2.9,-66.98),
                                   (15.43,111.51,2.44,-67.28)]:
                for j,(h,r,d) in enumerate([(0.,.68,.46),(.32,.94,1.14),(1.,1.,1.41),
                                              (3.7,1.,1.64),(6.1,.87,1.38),(7.,.68,.96)]):
                    loop=[]
                    for i in range(12):
                        a=i*pi/6
                        lateral=w*r*math.copysign(abs(sin(a))**.61,sin(a))
                        corner=abs(lateral/w)**5
                        y=edge+h+.28*corner+.114*s+.096*sin(x)
                        z=depth+d*cos(a)-lateral*x*.026-3.55
                        shade=.62+.18*cos(a)-.36*(h/7.)-.19*corner
                        colour=tuple(c*shade*.49 for c in (.314,.242,.196))
                        loop.append(detail.point(sculpt(s*.001*(x+lateral),1.62+y*.001,-z*.001),colour=colour))
                    if s<0:loop.reverse()
                    if j:detail.connect(last,loop)
                    else:detail.faces.append(loop)
                    last=loop
                detail.faces.append(last[::-1])

    # The collar moves with the chest. Bring the hidden bottom of the
    # neckline inside the roll and taper toward the jaw to avoid perforation
    # when the player looks sideways. Preserve every face landmark.
    for i,(x,z,h) in enumerate(skin.xyz):
        y=h-(.087 if man else 0.)
        if not man:
            # Vertex alpha is the source pigment weight at the sewn edge.
            # Fall off along the mastoid, preserving the front of the neck.
            keep=clamp((z-.012)/.046)
            skin.opacity[i]=keep*keep*(3.-2.*keep)
        # Set the old, shallow ear bed behind the new concha. Preserve
        # the mandibular angle and the weight transition into the neck.
        leaf=clamp((abs(x)-.059)/.013)*clamp((.026-abs(z-.019))/.013)
        leaf*=clamp((.044-abs(y-1.603))/.023)
        if not man:
            leaf*=.33
        if leaf>0.:
            skin.xyz[i]=(x*(1.-.14*leaf),z,h)
        if y<1.505:
            # Let the sternomastoid run into the clavicle gradually.
            t=clamp((1.505-y)/.078)
            t=t*t*(3.-2*t)
            radius=(x*x+(z-.011)**2)**.5
            target=(.058 if man else .052)+.004*t
            limit=min(1.,target/max(.0001,radius))
            # The rear arc is wider than the throat at the base of the
            # skull. Ease out the constraint, including its first derivative,
            # instead of pinching an entire ring at the last neck vertex.
            if man:
                transition=clamp((1.505-y)/.054)
                limit=1.-(1.-limit)*transition**2*(3.-2.*transition)
            skin.xyz[i]=(x*limit*(1.-.17*t),.011+(z-.011)*limit*(1.-.22*t)-.008*t,h-.01*t)
            if y<1.459:skin.weights[i]=mix('Chest','Neck',(y-1.416)/.043)
            if man:skin.colour[i]=(.9,.89,.86)
    from landmarks import fit
    fit(hero,(skin,eyes,detail))
    # Sculpt tools use unshifted coordinates. Set the final forward carriage
    # once for all layers, matching the guide, cranium and joint positions.
    for m in (skin,eyes,detail):
        m.xyz=[(x,z+.012,h-.021) for x,z,h in m.xyz]
