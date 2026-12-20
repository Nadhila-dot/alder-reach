"""Bind the separate Finch bust to the shared returnee skeleton.
Run with bpy 4.5.3, the archived dressed Finch source and a fresh output folder.
"""
import sys
from pathlib import Path
from math import sin,cos,pi,exp,sqrt
import bpy,bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(HERE))
from brows import groom

def fade(a,b,x):
    t=min(1.,max(0.,(x-a)/(b-a)))
    return t*t*(3-2*t)

def millimetres(v):
    return v*1000-Vector((0,0,1600))

def support(mesh):
    return BVHTree.FromPolygons([millimetres(v.co) for v in mesh.vertices],
                                [p.vertices[:] for p in mesh.polygons])

def bind(obj,groups):
    obj.vertex_groups.clear()
    cache={}
    for j,values in enumerate(groups):
        packed=sorted(((w,k) for k,w in values.items() if w>.0002),reverse=True)[:4]
        total=sum(w for w,k in packed)
        if not total:raise ValueError((obj.name,j))
        for w,name in packed:
            if name not in cache:
                assert name in obj.parent.data.bones,name
                cache[name]=obj.vertex_groups.new(name=name)
            cache[name].add([j],w/total,'REPLACE')

def maps(mesh,uv,finish,colour):
    # Store rest-space charts in the Blender source. glTF flips the V axis.
    ix=np.empty(len(mesh.loops),np.int32)
    mesh.loops.foreach_get('vertex_index',ix)
    for layer in list(mesh.uv_layers):
        mesh.uv_layers.remove(layer)
    for name,arr in [('UVMap',uv),('Finish',finish)]:
        layer=mesh.uv_layers.new(name=name,do_init=False)
        pairs=np.array(arr,np.float32)[ix]
        pairs[:,1]=1-pairs[:,1]
        layer.data.foreach_set('uv',pairs.ravel())
    for attr in list(mesh.color_attributes):
        mesh.color_attributes.remove(attr)
    dye=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='CORNER')
    dye.data.foreach_set('color',np.array(colour,np.float32)[ix].ravel())
    mesh.color_attributes.active_color=dye
    mesh.update()

def socket_samples(surface):
    # Measure the upper and lower margins on both sides of the fitted head.
    data={}
    for sign in (-1,1):
        gap=[]
        for step in range(4*14,4*51+1):
            x=step/4.
            def open_at(z):
                return surface.ray_cast((x*sign,151,z),(0,-1,0),50)[0] is None
            seed=next((y for y in (0,-1,1,-2,2,-3,3,-4,-5,-6) if open_at(y)),None)
            if seed is None:
                gap.append((0.,0.))
                continue
            ends=[]
            for direction in (-1,1):
                a,b=seed,seed+direction*14
                for _ in range(10):
                    mid=.5*(a+b)
                    if open_at(mid):a=mid
                    else:b=mid
                ends.append(a)
            gap.append(ends)
        data[sign]=gap
    def sample(x):
        arr=data[1 if x>=0 else -1]
        t=min(len(arr)-1.001,max(0.,(abs(x)-14)*4))
        i=int(t)
        return tuple(a+(b-a)*(t-i) for a,b in zip(arr[i],arr[i+1]))
    return sample

def lids(x,d,h,sample,part=None):
    lo,hi=sample(x)
    side='L' if x>0 else 'R'
    upper=h>(lo+hi)*.5 if part is None else part=='Upper'
    # Both margins meet at 18 percent of the aperture above the lower lid.
    width=hi-lo
    f=fade(99,110,d)*fade(13,1,abs(h-(hi if upper else lo)))
    w=min(1.,width*(.86/12.4 if upper else .192/2.5))
    return ('Lid' if upper else 'Lower')+side,w*(f if part is None else 1.)

def weights(x,d,h,sample):
    a=abs(x)
    side='L' if x>0 else 'R'
    if h<-98 and d<91:
        neck=fade(-99,-140,h)
        chest=fade(-151,-194,h)
        return dict(Head=1-neck,Neck=neck-chest,Chest=chest)
    if d<62:return dict(Head=1.)
    w={}
    if -23<h<21 and 13<a<51:
        key,value=lids(x,d,h,sample)
        w[key]=value
    else:value=0.
    w['Brow'+side]=fade(4,12,h)*fade(35,20,h)*fade(5,16,a)*fade(58,44,a)*(1-value)*fade(80,104,d)
    w['Cheek'+side]=.77*exp(-((h+23)/18)**2-((a-32)/17)**2)*(1-value)
    w['Smile'+side]=.8*exp(-((h+68)/12)**2-((a-22)/13)**2)
    jaw=fade(-46,-87,h)*fade(47,110,d)
    if a<25 and -80<h<-55 and d>105:
        jaw=jaw+(fade(-66,-69.4,h)-jaw)*fade(25,13,a)
    w['Jaw']=jaw*(1.-w['Smile'+side]*.74)
    w['Head']=1.-sum(w.values())
    return w

def trim(mesh):
    # Hide the shoulder crop beneath the scarf. Keep the sculpted jaw and
    # nape, taper the skull under the fitted hair and continue the neck.
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<1.448],context='VERTS')
    for v in bm.verts:
        x,d,h=millimetres(v.co)
        t=fade(-105,-143,h)*fade(97,65,d)
        if t:
            r=max(1.,sqrt(x*x+(d-12)**2))
            x+=(42*x/r-x)*t
            d+=(24+33*(d-12)/r-d)*t
            if v.is_boundary and h<-136:h=-205
        crown=fade(24,105,h)
        rear=fade(37,-27,d)*fade(-85,-29,h)
        x*=1.-.107*crown-.05*rear
        d+=6*rear-5.*crown*fade(38,99,d)
        h-=11*crown
        v.co=Vector((x,d,h+1600))*.001
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()

def refine_orbits(mesh):
    # Measurements on the approved neutral sculpt, in mm. Reduce the
    # exposed sclera at the two ends without translating the eye pivots.
    for vertex in mesh.vertices:
        x,d,h=millimetres(vertex.co)
        a=abs(x)
        if d<95 or not 9<a<56 or abs(h)>20:continue
        u=a-31.25
        inner=fade(25,17,a)*fade(10,16,a)
        outer=fade(35,47,a)*fade(55,48,a)
        middle=-3.2*inner+.59*outer
        envelope=fade(95,107,d)*fade(17,5,abs(h-middle))
        upper=fade(-1.6,1.6,h-middle)
        # Narrow temporal fan and soften the tear lake. Give the lower
        # margin one continuous arc beneath the pupil.
        # The active idle closes a further fraction of a millimetre.
        # Keep clearance above the pupil without rounding the outer fan.
        change=.21*exp(-((u-.8)/6.6)**2)-.98*outer
        lower=.43*exp(-((u+10.7)/3.9)**2)+.24*exp(-((u-8)/5.)**2)-.46*exp(-(u/6.4)**2)
        # The projected opening was nearly the right height, but showed
        # the whole upper limbus. Drape the tarsal plate over the iris
        # and lift the outer third of the lower lid towards the canthus.
        change-=(.62 if x>0 else .59)*exp(-((u-1.85)/9.1)**4)
        # Ease the central edge upward but retain the temporal overlap.
        change+=.53*exp(-((u+.42)/4.68)**2)
        lower+=.28*exp(-((u-8.)/5.3)**2)+.46*exp(-((u+10)/3.6)**2)
        lower+=.15*exp(-((u+1.)/5.2)**2)
        dh=change*upper+lower*(1-upper)
        dh-=.39*inner*(h-middle)*fade(7,2,abs(h-middle))
        dh-=.32*outer*(h-middle)*fade(7,2,abs(h-middle))
        h+=envelope*(dh-(.87 if x>0 else .52)*inner+(.12 if x>0 else .94)*outer)
        x+=(1 if x>0 else -1)*envelope*((1.06 if x>0 else 1.39)*outer-(.19 if x>0 else .87)*inner)
        # Give the upper margin some thickness where it rolls around
        # the globe. Taper the fold into the oblique orbital plane.
        plate=h-5.52+.023*(u-1.2)**2
        fold=fade(99,113,d)*fade(15,8,abs(u))*upper
        d+=fold*(.42*exp(-(plate/1.85)**2)-.49*exp(-((plate-3.1)/1.18)**2))
        # A rolled lower edge and a shallow trough below the orbicularis.
        q=h+9.9-.019*u*u-.075*u
        d+=fade(99,113,d)*fade(16,8,abs(u))*(.43*exp(-((q-2.1)/2.1)**2)-.32*exp(-(q/1.09)**2))
        vertex.co=Vector((x,d,1600+h))*.001
    mesh.update()

def refine_profile(mesh):
    for v in mesh.vertices:
        x,d,h=millimetres(v.co)
        if d<68 or h>0:continue
        a=abs(x)
        # Retain the projected tip and bridge, recess just the nasal ala.
        if -61<h<-13 and a<29:
            gate=fade(116,130,d)*fade(150,143,d)
            wing=fade(2,12,a)*fade(27,16,a)*exp(-((h+38)/10.8)**2)*gate
            # Fold the underside upwards inside the nostril. Keep the
            # columella, outside rim and resting plane of the philtrum.
            radius=((a-7.55)/3.74)**2+((d-139.4+.5*(a-7.55))/4.04)**2
            vault=exp(-radius**1.6)*fade(-32,-39,h)*fade(-48,-43,h)
            # Leave the rim in front of the recessed floor. Avoid lifting
            # the entire rim, which exposes the lit rear wall in profile.
            floor=exp(-((a-7.)/4.5)**4)*fade(144,138,d)*fade(129,134,d)*fade(-31,-39,h)*fade(-50,-44,h)
            h+=.68*vault+.39*wing-1.16*floor
            d-=2.86*wing+.82*vault+1.7*floor
            # Round the paired cartilages independently of the dorsal
            # tip. Roll the side wall into the alar sulcus, keeping the
            # width at the sill and the central profile fixed.
            pad=exp(-((a-12.6)/3.7)**2-((h+37.7)/5.1)**2)
            sulcus=exp(-((a-16.65+.023*(h+36)**2)/1.85)**2-((h+36)/6.5)**2)
            d+=gate*(.94*pad-.49*sulcus)
            x-=(.46*wing-.32*gate*pad)*(1 if x>0 else -1)
            h-=.49*gate*pad
        # Slightly lengthen the central underside, blend into the jaw.
        h-=1.27*fade(-86,-101,h)*fade(-120,-104,h)*fade(35,16,a)*fade(73,108,d)
        x+=.83*(1 if x>0 else -1)*exp(-((a-28)/14)**2-((h+91.)/10.)**2)*fade(70,96,d)
        v.co=Vector((x,d,h+1600))*.001
    mesh.update()

def refine_lips(mesh):
    # The native arch is already slightly parted. Tighten contact beside
    # the incisors and preserve the full travel of independent jaw weights.
    for v in mesh.vertices:
        x,d,h=millimetres(v.co)
        a=abs(x)
        if a>36 or d<100 or not -94<h<-44:continue
        mask=fade(102,123,d)*fade(33,19,a)
        seam=h+67.75
        lower=fade(.84,-.87,seam)
        contact=exp(-((a-12.4)/5.46)**2)
        bow=exp(-((a-5.2)/3.3)**2)
        h+=mask*(
            (.32+.62*contact)*lower*exp(-((seam+2.1)/5.7)**2)
            -.63*contact*(1-lower)*exp(-((seam-1.)/3.15)**2)
            +(.29*bow-.25)*exp(-((seam-8.2)/3.45)**2)
            -(.41+.006*x)*exp(-((a-20)/6.4)**2-(seam/6.)**2)
            -.64*exp(-((a-8.)/7.)**2-((seam+8.7)/3.9)**2))
        d+=mask*(.79*exp(-((a-6)/7.)**2-((seam+6.)/4.8)**2)
                 -.66*exp(-(a/6.7)**2-((seam+4.4)/4.8)**2)
                 -.57*exp(-((a-19)/5.1)**2-(seam/3.3)**2)
                 +.36*exp(-((a-4.1)/2.)**2-((seam-12)/5.2)**2))
        v.co=Vector((x,d,h+1600))*.001
    mesh.update()

def face(obj):
    trim(obj.data)
    refine_orbits(obj.data)
    refine_profile(obj.data)
    refine_lips(obj.data)
    surface=support(obj.data)
    sample=socket_samples(surface)
    uv=[];finish=[];col=[];groups=[]
    for v in obj.data.vertices:
        x,d,h=millimetres(v.co)
        a=abs(x)
        groups.append(weights(x,d,h,sample))
        # Project only the front of the head. Depth remains available
        # for the inner cheek, nostril and wet edges during animation.
        # Signed distance from the actual lash line, in mm. Interior
        # faces receive a separate lining code in the folded oral cavity.
        border=0.
        if 13<a<51 and -20<h<20 and d>100:
            lo,hi=sample(x)
            if hi>lo:
                upper=h>(hi+lo)*.5
                edge=abs(h-(hi if upper else lo))
                border=(1 if upper else -1)*fade(4.3,.12,edge)*fade(100,108,d)
        uv.append((.5+.42*border,d/235+.34))
        finish.append((.5+x/200,.4375-h/320))
        cover=fade(42,95,d)*fade(79,56,a)*fade(-119,-97,h)
        ao=1.
        if d>17 and -113<h<70:
            n=v.normal
            u=n.orthogonal().normalized()
            b=n.cross(u)
            origin=Vector((x,d,h))+n*.064
            for i in range(12):
                t=i*2.39996
                height=(i+.5)/12
                ray=n*sqrt(height)+(u*cos(t)+b*sin(t))*sqrt(1-height)
                hit=surface.ray_cast(origin,ray,14.)[3]
                if hit is not None:ao-=.073*(1.-hit/14.)
        col.append((ao,ao,ao,cover))
    maps(obj.data,uv,finish,col)
    bind(obj,groups)
    return sample

def replace_mesh(obj,verts,faces,mat):
    mesh=bpy.data.meshes.new(obj.name+' surface')
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    for p in mesh.polygons:p.use_smooth=True
    mesh.update()
    obj.data=mesh

def eyes(rig,parts):
    obj=bpy.data.objects['Eyes']
    vertices=[];polys=[];uv=[];finish=[];col=[];groups=[]
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    for i,side in enumerate(['L','R']):
        sphere=parts['Globe '+str(i)]
        centre=sphere.location.copy()
        bone=rig.data.edit_bones['Eye'+side]
        bone.translate(centre-bone.head)
        for fixed,src in enumerate([sphere,parts['Canthal rim'+('.001' if i else '')]]):
            base=len(vertices)
            for v in src.data.vertices:
                point=v.co if fixed else centre+v.co
                x,d,h=(point-centre)*1000
                vertices.append(tuple(point))
                uv.append((.5-x/40.,.5-h/40.))
                finish.append((.5-x/13.05,.5-h/13.05))
                col.append((.24,.33,.185,0. if fixed else 1.))
                groups.append({'Head' if fixed else 'Eye'+side:1.})
            polys.extend(tuple(base+j for j in poly.vertices) for poly in src.data.polygons)
    bpy.ops.object.mode_set(mode='OBJECT')
    replace_mesh(obj,vertices,polys,obj.data.materials[0])
    maps(obj.data,uv,finish,col)
    bind(obj,groups)

def details(rig,head,teeth,sample):
    # Retain the production fingernails, replace the old face attachments.
    obj=bpy.data.objects['Expression']
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z>1.],context='VERTS')
    bm.to_mesh(obj.data)
    bm.free()
    vertices=[];polys=[];col=[];groups=[]
    crown=teeth.data
    dye=crown.color_attributes['Dye']
    shades=[None]*len(crown.vertices)
    for loop in crown.loops:
        c=dye.data[loop.index].color
        shades[loop.vertex_index]=(.86*c[0]+.019,.84*c[1]+.014,.82*c[2]+.011,1.)
    for v in crown.vertices:
        incisor=teeth.vertex_groups[v.groups[0].group].name=='Head'
        inset=.00065 if incisor else 0.
        vertices.append((v.co.x,v.co.y-inset,v.co.z+.49*inset))
        groups.append({teeth.vertex_groups[v.groups[0].group].name:1.})
        col.append(tuple(.71*c for c in shades[v.index][:3])+(1.,))
    polys.extend(tuple(f.vertices) for f in crown.polygons)
    # Small studs sit in the new lobes, in front of the ear cartilage.
    for sign in [-1,1]:
        start=len(vertices)
        for j in range(9):
            lat=pi*((j+.25)/8.5-.5)
            for i in range(12):
                lon=i*pi/6
                vertices.append(((sign*72.2+2.73*cos(lat)*sin(lon))*.001,
                                 (.0302+2.73e-3*cos(lat)*cos(lon)),1.5624+.00273*sin(lat)))
                k=start+j*12+i
                m=start+j*12+(i+1)%12
                if j:polys.append((k-12,k,m,m-12))
                gold=.58+.33*cos(lat)*cos(lon+.55)
                col.append((gold,.58*gold,.135*gold,1.))
                groups.append({'Head':1.})
        polys.append(tuple(range(start+11,start-1,-1)))
        polys.append(tuple(range(start+96,start+108)))
    # Curved, dark inner mouth behind the arches. Seat it against the
    # inside cheek and let the floor move with the mandible.
    for j in range(7):
        t=j/6
        for i in range(17):
            x=(i-8)*.003
            vertices.append((x,.108-21*x*x,1.548-.038*t))
            col.append((.024+.016*t,.004,.005,1.))
            groups.append({'Head':1-t,'Jaw':t})
            k=len(vertices)-1
            if j and i:polys.append((k-18,k-17,k,k-1))
    groom(head,obj.data.materials[0],portrait=True)
    guide=bpy.data.collections['Optional brows and lashes']
    for curve in list(guide.objects):
        region=curve.name.split('.')[0]
        for j,line in enumerate(curve.data.splines):
            pts=line.points
            root=millimetres(pts[0].co.xyz)
            brow=region=='Brow'
            if brow and j%3==2:continue
            if brow:
                k='Brow'+('L' if root.x>0 else 'R')
                w=weights(*root,sample).get(k,0.)
            else:
                k,w=lids(*root,sample,region)
            for t,point in enumerate(pts):
                tangent=pts[min(t+1,len(pts)-1)].co.xyz-pts[max(0,t-1)].co.xyz
                sideways=tangent.cross(Vector((0,1,0))).normalized() if brow else Vector((1,0,0))
                radius=point.radius*(.000078 if brow else .000106 if region=='Upper' else .000097)
                tone=.87+.36*sin(j*1.37)+.33*t/(len(pts)-1)
                for direction in (-1,1):
                    vertices.append(tuple(point.co.xyz+sideways*(direction*radius)))
                    groups.append({k:w,'Head':1.-w})
                    col.append((.058*tone,.028*tone,.015*tone,1.) if brow else (.021*tone,.012*tone,.008*tone,1.))
                k0=len(vertices)
                if t:polys.append((k0-4,k0-3,k0-1,k0-2))
        bpy.data.objects.remove(curve,do_unlink=True)
    bpy.data.collections.remove(guide)
    # Keep the accessory mesh separate so the glTF exporter can pack
    # the fingernails without changing the facial detail chart.
    mesh=bpy.data.meshes.new('Crown and lashes')
    detail=bpy.data.objects.new('FinchDetail',mesh)
    bpy.context.scene.collection.objects.link(detail)
    detail.parent=rig
    detail.modifiers.new('Returnee','ARMATURE').object=rig
    mesh.from_pydata(vertices,[],polys)
    mesh.materials.append(obj.data.materials[0])
    for f in mesh.polygons:f.use_smooth=True
    mesh.update()
    chart=[(.5+v[0],1.6-v[2]) for v in vertices]
    maps(mesh,chart,chart,col)
    bind(detail,groups)

def dress_cards():
    # Art-direct the existing three guide layers together, preserving the
    # loose strand chart, comb normals, visibility and spring-chain binds.
    for layer in ('GroomBase','GroomBody','GroomWisp'):
        ob=bpy.data.objects[layer]
        m=ob.data
        coords=np.empty(len(m.vertices)*3,np.float32)
        m.vertices.foreach_get('co',coords)
        points=coords.reshape(-1,3)
        # A guide has a pair of vertices per cross-section. Shift the pair
        # together so that the card keeps its width and texture direction.
        counts=np.zeros(len(points),np.int32)
        for face in m.polygons:
            for idx in face.vertices:counts[idx]+=1
        assert len(points)%2==0
        start=True
        for i in range(0,len(points),2):
            x,d,h=(points[i]+points[i+1])*500.-[0,0,1600]
            if start:
                seed=sin(i*1.326)
                phase=i*1.48
            start=counts[i]==1 and not start
            side=1 if x>0 else -1
            a=abs(x)
            cheek=fade(32,53,a)*fade(78,65,a)*fade(54,91,d)*fade(63,21,h)*fade(-89,-60,h)
            short=layer=='GroomWisp'
            # Break up parallel ends in front of the ear. Turn some of
            # the cheek fibres back towards the stud, away from the eye.
            fan=cheek*(1. if short else .25)
            dx=fan*side*(1.9+3.5*seed+1.24*sin(h*.079+phase))
            dd=fan*(2.+4.6*seed-8.4*fade(6,-62,h))
            dh=fan*seed*7.*fade(25,-25,h)
            # Pull the blunt lower edge under the occiput. The ribbon
            # around the knot remains fixed and the free length fans out.
            nape=fade(-17,-86,h)*fade(-1,-31,d)*fade(-79,-49,d)
            dd+=12.*nape
            dh+=nape*(14.+4.*sin(.1*x)+seed*(3.8 if short else 1.))
            tail=fade(-67,-107,d)*fade(14,-59,h)
            dx+=tail*(.17*(x+5)+1.65*seed)
            dd+=tail*(11.2+(.21*(d+108))+seed*(3.4 if short else 1.))
            dh+=tail*2.*sin(.072*h+phase)
            # Let the fine flyaways break the cut line at the part.
            crown=fade(33,77,h)*fade(-12,72,d)
            dd+=crown*(1.6+seed*(1.8 if short else .42))
            dh+=crown*seed*(2.45 if short else .65)
            # Separate the wisps near the part. The main cards sit
            # just below them and keep their two-sided comb normals.
            part=fade(36,57,h)*fade(86,68,h)*fade(75,114,d)*fade(55,16,a)
            if short:
                dx+=part*(3.2*seed+1.42*sin(phase+.17*h))
                dd+=part*(2.6+2.7*seed)
                dh+=part*(4.3*seed-1.9+1.47*sin(phase+.18*x))
            elif layer=='GroomBody':
                dd-=part*(1.55+.66*seed)
                dh+=part*(.83+1.25*seed)
            points[i:i+2]+=np.array([dx,dd,dh])*.001
        m.vertices.foreach_set('co',coords)
        m.update()

def install(rig):
    with bpy.data.libraries.load(str(HERE/'Finch-study.blend')) as (src,dst):
        dst.objects=[key for key in src.objects if key.startswith(('Finch study','Globe ','Canthal rim','Crowns'))]
    parts={ob.name:ob for ob in dst.objects}
    head=bpy.data.objects['Features']
    head.data=parts['Finch study'].data
    head.data.materials.clear()
    mat=bpy.data.materials.new('FinchSkin')
    mat.diffuse_color=(.43,.19,.14,1)
    head.data.materials.append(mat)
    sample=face(head)
    dress_cards()
    eyes(rig,parts)
    details(rig,head,parts['Crowns'],sample)
    for ob in parts.values():bpy.data.objects.remove(ob,do_unlink=True)
    bpy.context.view_layer.update()

if __name__=='__main__':
    source=Path(sys.argv[1]).resolve()
    dest=Path(sys.argv[2]).resolve()
    dest.mkdir(parents=True,exist_ok=True)
    if source==dest/'Finch.blend':raise ValueError('Use a fresh output directory')
    sys.path.insert(0,str(HERE.parents[1]))
    import finch
    bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
    rig=bpy.data.objects['Finch']
    if any(ob.name=='FinchDetail' for ob in rig.children):raise ValueError('Already fitted')
    install(rig)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Finch.blend'),compress=True)
    # The archived source includes preview nodes added after the production
    # export. A connected Base Color makes glTF export VEC3 and discard the
    # fibre visibility and fixed-corner channels. Strip previews in memory only.
    for ob in rig.children:
        if ob.type=='MESH':
            for mat in ob.data.materials:
                mat.use_nodes=False
    finch.export_meshes(rig)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in [rig,*rig.children]:
        if obj.name!='BodyTemplate' and not obj.hide_render:obj.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(dest/'finch.glb'),export_animations=False,use_selection=True,
        export_copyright=finch.CREDIT,export_vertex_color='ACTIVE',export_texcoords=True,
        export_yup=True,export_skins=True)
