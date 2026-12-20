"""Fit the jacket, sleeves and trousers to the posed donor mesh in Blender.

Weld UV islands before tailoring so the deltoid runs into the shoulder yoke
and the seat runs into the leg. Keep the original uncut mesh in Finch.blend.
"""
from math import sin,cos,exp,atan2,pi
import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from studio import clamp,mix,pigment


def close_yoke(verts,faces,lookup):
    """Reconstruct the area deleted under the donor's long hair.

    Sew cross-grain rows to the existing border and bow them out to the
    shoulder blades. Reuse its vertices so there is no moving patch seam.
    """
    left=[3723,3726,2805,3700,2808,2809,3696,2861,2862,3451,3526,
          3530,3531,3532,3464,3453,3454,2726,2727]
    right=[3723,4223,2793,2789,2788,2787,2786,4337,4370,2768,2770,
           3731,2536,2533,3728,4291,3733,2532,2530,2524,2528,4166]
    # Advance the two borders by height, preserving even the short darts.
    i=j=0
    last=[lookup[3723]]
    while i<len(left)-1 or j<len(right)-1:
        def next_height(edge,k):
            return verts[lookup[edge[k+1]]][1] if k+1<len(edge) else 9.
        a,b=next_height(left,i),next_height(right,j)
        if a<b+.016:i+=1
        if b<a+.016:j+=1
        l,r=lookup[left[i]],lookup[right[j]]
        row=[l]
        lo,hi=Vector(verts[l]),Vector(verts[r])
        count=max(2,round((hi.x-lo.x)/.025))
        for step in range(1,count):
            t=step/count
            p=lo.lerp(hi,t)
            p.z+=sin(pi*t)*min((hi.x-lo.x)*.13,.026)
            row.append(len(verts))
            verts.append(tuple(p))
        row.append(r)
        x=y=0
        while x<len(last)-1 or y<len(row)-1:
            if y==len(row)-1 or (x<len(last)-1 and (x+1)*len(row)<=(y+1)*len(last)):
                tri=(last[x],last[x+1],row[y])
                x+=1
            else:
                tri=(last[x],row[y+1],row[y])
                y+=1
            if len(set(tri))==3:faces.append(tri)
        last=row


def cut(source,jacket,man):
    coords,tris,_,_,kinds,seam,_=source
    # A strip of pelvis is common to both patterns under the belt.
    parts=('Torso','Arms','Pelvis') if jacket else ('Legs','Pelvis','Torso')
    start=.875 if jacket else .171
    end=1.46 if jacket else 1.047
    verts=[]
    lookup={}
    faces=[]
    arms=[]
    for tri in tris:
        if kinds[tri[0]] not in parts:continue
        idx=[seam[i] for i in tri[::-1]]
        if all(coords[i][1]<start-.045 for i in idx) or all(coords[i][1]>end+.025 for i in idx):continue
        face=[]
        for i in idx:
            if i not in lookup:
                lookup[i]=len(verts)
                if kinds[i]=='Arms':arms.append(len(verts))
                verts.append(coords[i])
            face.append(lookup[i])
        if len(set(face))==3:faces.append(face)

    if jacket:close_yoke(verts,faces,lookup)
    mesh=bpy.data.meshes.new('Cloth pattern')
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    form=bpy.data.objects.new('Fitting',mesh)
    bpy.context.collection.objects.link(form)
    bpy.context.view_layer.objects.active=form
    group=form.vertex_groups.new(name='Sleeve')
    if arms:group.add(arms,1.,'REPLACE')
    # Relax the tension of the T-pose at the armhole before draping.
    mod=form.modifiers.new('Ease','SMOOTH')
    mod.factor=.47
    mod.iterations=4 if jacket else 2
    bpy.ops.object.modifier_apply(modifier=mod.name)
    smooth=form.modifiers.new('Tailor','SUBSURF')
    smooth.levels=2
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    cloth=bmesh.new()
    cloth.from_mesh(form.data)
    weights=cloth.verts.layers.deform.active
    # Real edge loops for hems. No clamped or overlapping triangles.
    def plane(y,above):
        bmesh.ops.bisect_plane(cloth,geom=list(cloth.verts)+list(cloth.edges)+list(cloth.faces),
            plane_co=(0,y,0),plane_no=(0,1,0),dist=.000001,clear_outer=above,clear_inner=not above)
    plane(start,False)
    plane(end,True)
    if jacket:
        # The cuff is higher than the slightly dropped back hem.
        for y in ([.947,1.037] if man else [.919,.982]):
            bmesh.ops.bisect_plane(cloth,geom=list(cloth.verts)+list(cloth.edges)+list(cloth.faces),
                plane_co=(0,y,0),plane_no=(0,1,0),dist=.000001)
        remove=[]
        for v in cloth.verts:
            arm=v[weights].get(0,0.) if weights else 0.
            if v.co.y < ((1.037 if man else .919) if arm>.5 else (.947 if man else .982))-.000002:
                remove.append(v)
        bmesh.ops.delete(cloth,geom=remove,context='VERTS')
    cloth.normal_update()
    cloth.verts.index_update()
    profile=[]
    for v in cloth.verts:
        arm=v[weights].get(0,0.) if weights else 0.
        profile.append((tuple(v.co),tuple(v.normal),arm))
    faces=[tuple(v.index for v in face.verts) for face in cloth.faces]
    cloth.free()
    bpy.data.objects.remove(form,do_unlink=True)
    bpy.data.meshes.remove(mesh)
    return profile,faces


def waist(x,y,z):
    if y<1.042:
        if z>.035:return mix('Hips','Train',(1.04-y)/.135)
        return mix('Hips','HemL' if x>0 else 'HemR',(1.038-y)/.125)
    if y<1.17:return mix('Hips','Spine',(y-1.042)/.128)
    return mix('Spine','Chest',(y-1.17)/.12)


def sleeve(x,y,z):
    side='L' if x>0 else 'R'
    return mix('Elbow'+side,'Arm'+side,(y-1.03)/.112) if y<1.31 else mix('Arm'+side,'Chest',(y-1.31)/.132)


def pants(x,y,z):
    side='L' if x>0 else 'R'
    if y>.735:return mix('Hip'+side,'Hips',(y-.793)/.126)
    return mix('Knee'+side,'Hip'+side,(y-.423)/.147)


def fold(distance,width):
    """Rolled edge along a cut line with a narrow valley on its pressure side."""
    d=distance/width
    return exp(-.78*d*d)-.78*exp(-2.4*(d+.99)**2)


def turned_hem(m,shape,faces,points,start,dye,man):
    # Trace each cut edge on the original panel. Offset the facing along
    # the panel normal and return it up inside the coat. Copy its skin weights.
    level=.947 if man else .982
    edge=set()
    for f in faces:
        for a,b in zip(f,f[1:]+f[:1]):
            if (b,a) in edge:edge.remove((b,a))
            else:edge.add((a,b))
    border={i:j for i,j in edge if abs(shape[i][0][1]-level)<.00002 and shape[i][2]<.1}
    i=next(iter(border))
    ordered=[i]
    while border[i]!=ordered[0]:
        i=border[i]
        ordered.append(i)
        assert len(ordered)<=len(border)
    prev=[start+j for j in ordered]
    for up,out,shade in [(-.002,-.001,.76),(-.001,-.004,.59),(.006,-.011,.64),(.017,-.026,.63)]:
        row=[]
        for j in ordered:
            x,y,z=points[j]
            n=shape[j][1]
            row.append(m.point((x+out*n[0],y+up,z+out*n[2]),weights=m.weights[start+j],
                               colour=tuple(shade*c for c in dye)))
        m.connect(prev,row)
        prev=row
    m.group=waist
    path=[]
    for j in ordered+[ordered[0]]:
        x,y,z=points[j]
        nx,_,nz=shape[j][1]
        if not path or (Vector(path[-1])-Vector(points[j])).length>.003:
            path.append((x+.0006*nx,y+.0001,z+.0006*nz))
    m.seam(path,.0015,'575c64' if man else '605a40',5,steps=1)


def fitted(m,source,jacket,colour):
    man=m.hero.male
    shape,faces=cut(source,jacket,man)
    start=len(m.xyz)
    pts=[]
    dye=pigment(colour)
    for (x,y,z),normal,arm in shape:
        nx,ny,nz=normal
        s=1. if x>=0 else -1.
        a=abs(x)
        if jacket:
            t=clamp((y-1.27)/.155)
            # Grade the two cuts independently. Bridge cloth over the sternum.
            # Drop the top of the sleeve toward the arm pivot, leaving a
            # sloping trapezius from neckline to acromion.
            drape=clamp((a-.063)/.132)*clamp((y-1.21)/.176)
            y-=(.035 if man else .041)*drape
            if not man:
                y-=.008*drape*clamp(-x/.103)
                # Curve the jacket opening under the diagonal scarf fold.
                y-=.047*clamp((y-1.337)/.101)*clamp((.115-a)/.055)*clamp((.041-z)/.084)
            if man:
                # The strap bears on one clavicle. Let its shoulder sit
                # lower and pull a crease towards the opposite armhole.
                y-=.007*drape*clamp(x/.12)
            if not man:
                # Preserve the waist instead of bridging ribs to hips.
                waist_in=exp(-((y-1.111)/.108)**2)
                x*=1.-.075*waist_in*(1.-arm)-.049*drape
                z+=.014*waist_in*clamp(-z/.11)*(1.-arm)
            chest=exp(-((y-1.278)/.115)**2)
            front=clamp((-z-.025)/.055)*(1.-arm)
            if man:
                x*=1.+(1.-arm)*(.113*chest+.084*exp(-((y-1.12)/.16)**2)-.073*clamp((1.08-y)/.19))
                z+=front*chest*.037+.015*chest*(1.-arm)
            else:
                z+=front*chest*.006
            spread=(.042 if man else .048)+(.087 if man else .114)*chest
            z=min(z, z+(spread*-1.+.9*x*x-z)*front)
            # Broad diagonal tension off the placket with local compression at
            # each hip, armpit and crook of the elbow.
            belly=exp(-((y-1.065)/.096)**2)
            # Tension rays originate at the armhole and the fastened hem.
            # The strap compresses only the side it crosses.
            outer=clamp((a-.018)/.085)
            relief=outer*(.007*fold(y-1.11+.47*a+s*.009,.018)
                          +.004*fold(y-1.016+.29*a-s*.006,.011))*belly
            relief+=.0053*fold(a-.092+.19*(y-1.175),.021)*exp(-((y-1.148)/.119)**2)
            relief+=.0048*fold(y-1.205-.53*(a-.055),.013)*outer*exp(-((a-.127)/.071)**2)
            relief-=.004*fold(y-1.263+.46*(a-.12),.012)*outer*chest
            if man:
                relief-=.006*exp(-((x-.69*(y-1.226))/.025)**2)*chest
            if arm>.5:
                theta=atan2(z,(a-.239))
                inner=clamp(.51-z/.095)
                elbow=1.086+.016*s+.26*z
                pinch=exp(-((y-elbow)/.077)**2)
                # Concentrate compression at the front of the bent arm.
                relief=(.0105*fold(y-elbow-.22*(a-.25),.015)
                        +.0051*fold(y-elbow-.048+.49*(a-.25),.012)
                        +.006*fold(y-elbow+.033+.13*z,.01))*(.27+.73*inner)
                relief+=.004*fold(y-1.27+.72*(a-.216)-.34*z,.016)*clamp((a-.19)/.055)
                relief+=.0035*fold(z-.018+.125*(y-1.21),.013)*exp(-((y-1.226)/.122)**2)
                if not man:relief+=.005*fold(y-.962-.024*cos(theta+s),.014)
                # A biased sleeve twists slightly into its cuff. The
                # outside of the elbow stays taut opposite the fold fan.
                angle=theta+s*.55
                elbow_fold=fold(y-elbow-.077+.032*cos(angle),.012)
                relief+=.009*elbow_fold*clamp(.7-.43*sin(angle))
                relief+=.006*fold(y-elbow-.108+.038*cos(angle),.013)*inner
                relief+=.005*fold(y-1.268+.049*cos(angle),.026)*clamp((a-.154)/.11)
                if not man:
                    # The back of a flexed sleeve bulges between seam and
                    # cuff. Two opposing folds meet on the inside.
                    relief+=.0061*fold(y-elbow+.023+.46*z+.023*cos(angle*2.),.013)
                    relief+=.0047*fold(y-elbow-.041-.36*z+.017*sin(angle),.012)
                    relief+=.0038*fold(y-1.221+.27*z+.019*cos(angle),.015)
                    relief+=.006*fold(y-.955+.033*sin(angle),.009)
                ease=(.008 if man else .005)+.0013*pinch
                # Sleeve cap tension follows the grain down the arm. Stagger
                # the two compression fans to keep the outer elbow smooth.
                roll=exp(-((y-1.269)/.102)**2)
                relief*=.87+.12*sin(3*angle+12*y)
                relief-=.0043*roll*fold(z+.03*s-.12*(y-1.244),.019)
                relief+=.0036*pinch*fold(y-elbow+.061+.54*z+s*.011,.009)*inner
                # Preserve the round of the deltoid without a separate sleeve cap.
                x+=s*arm*(.004 if man else -.008)*clamp((y-1.16)/.177)
            else:
                ease=.013 if man else .010
                ease+=(.009 if man else .007)*belly+.006*clamp((1.02-y)/.066)
                z+=.023*(1.-t)*clamp((z+.013)/.06)*exp(-((y-1.147)/.17)**2)
                # A slightly longer back, with a bias on the bag side.
                y-=clamp((1.09-y)/.114)*(.027+.023*clamp(z/.099)+.009*sin(x*29+z*15))
                if not man and y<1.055:x*=1.-.024*clamp((1.055-y)/.105)
            if arm<.5:
                # Shaped side panels hang under gravity from the lower rib.
                # Add an opposing roll where the belt arrests the cloth.
                relief+=.006*outer*fold(y-1.006-.11*x+.22*z,.011)
                relief+=.004*fold(y-1.058+.21*x-.23*z,.011)*outer
                if man:relief+=.003*fold(y-1.193+.48*x,.017)*chest
                # Pinch at the armpit, broaden the diagonal running to
                # the lower placket and release the waist on the far side.
                radial=exp(-((a-.129)/.065)**2)
                relief+=.008*fold(y-1.179-.67*(a-.104)+s*.023,.016)*radial
                relief+=.006*fold(y-1.123-.32*(a-.084)+s*.019,.014)*radial
                relief+=.005*fold(y-1.282-.7*(a-.133),.014)*radial
                relief+=.005*fold(y-1.015-.34*x-.11*z,.016)*outer
                back=clamp((z-.02)/.065)
                # Across the back, the two armholes pull away from the
                # centre seam. Below them the cord gathers the free panel.
                if man:
                    relief-=back*.006*fold(x+.67*(y-1.214),.03)*chest
                else:
                    draw=y-1.091+.10*x
                    relief-=.0047*exp(-((x+.74*(y-1.21))/.028)**2)*chest
                    relief+=.006*fold(draw-.036-.148*a,.015)*back
                    relief+=.0067*fold(draw+.034+.21*a,.019)*back
                    relief+=.003*sin(96*x+13*y)*back*exp(-((y-1.254)/.125)**2)
                    relief+=back*(.005*fold(draw-.023-.15*a,.014)
                                  -.006*fold(draw,.018)
                                  +.004*sin(x*128.+8*y)*exp(-(draw/.065)**2))
                relief+=back*.0064*fold(y-1.205-.48*a+s*.016,.017)*radial
            bone=waist(x,y,z)
            if arm<.1 and not man and y<1.01:
                # Extend the hem beyond the waistband as the pelvis twists.
                edge=clamp((1.01-y)/.054)
                x*=1.+.027*edge
                z*=1.+.044*edge
            # The same sleeve weight field flows through the welded armhole.
            if arm>0:
                bone={key:w*(1.-arm) for key,w in bone.items()}
                for key,w in sleeve(x,y,z).items():bone[key]=bone.get(key,0.)+arm*w
            ease*=1.-.56*t*clamp((.15-a)/.05)
            # Deepen the under-arm fold where the two cloth layers touch.
            shade=1.-.34*clamp((1.37-y)/.115)*exp(-((a-.18)/.034)**2)*exp(-((y-1.25)/.09)**2)
        else:
            # Ease toward the boot and keep the thigh/calf transition.
            knee=exp(-((y-.48)/.061)**2)
            shin=exp(-((y-.235)/.061)**2)
            hip=exp(-((y-.795)/.073)**2)
            # Bias-cut creases fan out behind the knee. The patella
            # stretches the front smooth. Fabric stacks on the boot rim.
            reverse=clamp(.5+z/.125)
            lateral=a-.109
            relief=.0028*fold(lateral-.021-.055*(y-.57),.019)*exp(-((y-.65)/.16)**2)
            relief+=.007*fold(y-.49-.41*lateral-.011*s,.013)*reverse
            relief+=.005*fold(y-.466+.36*lateral+.018*s,.011)*reverse
            relief+=.004*fold(y-.429-.38*lateral,.015)*(.45+.55*reverse)
            relief+=.0045*fold(y-.542+.43*lateral,.019)*clamp(abs(lateral)/.068)
            relief+=.0048*fold(y-.245+.43*z+.014*s,.014)
            relief+=.0067*fold(y-.218-.36*z,.012)
            relief+=.0038*fold(y-.282-.56*lateral+.007*s,.013)
            relief+=hip*(.0045*fold(y-.827+.35*a,.018)+.0034*fold(y-.792+.52*a,.011))
            # Tension on the outside of a flexing leg forms a second
            # diagonal where it meets the side seam and boot collar.
            relief+=.006*fold(y-.453-.56*lateral+.016*s,.012)*clamp(.6-z*6.)
            relief+=.0045*fold(y-.273+.33*lateral-.18*z+.008*s,.014)
            relief+=.007*fold(y-.76+.48*(a-.084)-.008*s,.016)*clamp(.41-z*6.)
            relief+=.006*fold(y-.732+.54*(a-.09)+.013*s,.014)*clamp(.51-z*6.)
            relief+=.005*fold(y-.298-.49*lateral+.011*s,.009)*clamp(.48-z*5.)
            relief*=1.18+.16*sin(y*14.+z*31.+s*.5)
            ease=(.013 if man else .006)+.004*shin+.003*knee
            x+=s*.006*clamp((.86-y)/.32)
            if man:
                x*=1.-.105*clamp((y-.65)/.16)
                z*=1.-.14*clamp((y-.67)/.13)
            else:
                x*=1.+.018*hip
                z-=.006*hip*clamp(-z/.074)
            shade=1.-.19*exp(-((y-.507)/.14)**2)*clamp(-z/.087)
            shade+=.21*exp(-((y-.64)/.159)**2)*clamp(-z/.1)
            bone=pants(x,y,z)
        amount=ease+relief
        # Limit expansion at the inside leg and at horizontal cut edges.
        if not jacket and nx*s<0:amount*=clamp(a/.06)
        pt=(x+nx*amount,y+ny*amount*.61,z+nz*amount)
        if not jacket:
            # Tuck the fabric into the waistband *below* the moving coat.
            # Only the hidden part narrows, so the seat keeps the original
            # contour in profile even with a large thigh flexion.
            tuck=clamp((y-(.846 if man else .891))/.069)
            tuck=tuck*tuck*(3.-2.*tuck)
            pt=(pt[0]*(1.-.179*tuck),pt[1],pt[2]*(1.-.22*tuck))
        pts.append(pt)
        shade*=max(.64,1.+.26*relief/.01)
        m.point(pt,weights=bone,colour=tuple(value*shade for value in dye))
    m.faces.extend(tuple(start+i for i in f) for f in faces)
    if jacket:turned_hem(m,shape,faces,pts,start,dye,man)
    # Cross-sections before patch pockets, boots or loose accessories can
    # bias the silhouette. Compare cuts in the same rest space as the donor.
    zones=[('chest',1.27),('waist',1.094)] if jacket else [('seat',.846),('knee',.495)]
    for name,h in zones:
        widths=[]
        for points in ([p for p,_,_ in shape],pts):
            band=[p for p,(_,_,arm) in zip(points,shape) if arm<.08 and abs(p[1]-h)<.012]
            width=max(p[0] for p in band)-min(p[0] for p in band)
            widths.append(round(1000*width))
        print(m.hero.name,name,'base / cloth in mm',*widths)
    return BVHTree.FromPolygons(pts,faces)


def on_cloth(tree,x,y,depth=.002,back=False):
    # Place pockets and straps from the final cloth, including its folds.
    s=1 if back else -1
    hit=tree.ray_cast((x,y,s*.39),(0,0,-s))[0]
    return (x,y,(hit.z if hit else s*.092)+s*depth)
