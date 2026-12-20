"""Mesh tools for the two returnees. Input space is metres, Y up, -Z forward."""
from math import exp, sin, cos, tau, pi, sqrt
import bpy
from mathutils import Vector as V
from paint import ASSETS


def clamp(t):
    return min(1.,max(0.,t))


def mix(a,b,t):
    t=clamp(t)
    return {a:1-t,b:t}


def spline(points,steps=3):
    out=[]
    for i in range(len(points)-1):
        a,b,c,d=(points[min(max(i+n,0),len(points)-1)] for n in [-1,0,1,2])
        for j in range(steps):
            t=j/steps
            out.append(tuple(q+.5*t*(r-p+t*(2*p-5*q+4*r-s+t*(3*(q-r)+s-p)))
                             for p,q,r,s in zip(a,b,c,d)))
    return out+[points[-1]]


def pigment(hexcode):
    return tuple((x/255.)**2.2 for x in bytes.fromhex(hexcode))


class Skin:
    def __init__(self,hero,name,material):
        self.hero=hero
        self.name=name
        self.mat=material
        self.xyz=[]
        self.faces=[]
        self.weights=[]
        self.uv=[]
        self.corner_uv=[]
        self.aux=[]
        self.colour=[]
        self.opacity={}
        self.group='Head'
        self.tint='ffffff'
        self.code=.1
        self.scale=hero.body
        hero.meshes.append(self)

    def point(self,p,uv=None,extra=None,weights=None,colour=None):
        w=weights or self.group
        if callable(w):w=w(*p)
        self.weights.append({w:1.} if isinstance(w,str) else w)
        self.xyz.append(self.scale(p))
        self.uv.append(uv or (p[0]*2.1,p[1]*2.1))
        self.aux.append(extra or (self.code,.5))
        self.colour.append(colour or pigment(self.tint))
        return len(self.xyz)-1

    def connect(self,lo,hi,closed=True):
        for i in range(0 if closed else 1,len(hi)):
            self.faces.append((lo[i-1],hi[i-1],hi[i],lo[i]))

    def loft(self,rows,colour,n=20,shape=None,cap=True,power=1.,steps=1):
        self.tint=colour
        def pow1(x):return x*abs(x)**(power-1) if x else 0.
        for j,(y,w,d,x,z) in enumerate(spline(rows,steps)):
            ring=[]
            for i in range(n):
                a=i*tau/n
                p=(x+w*pow1(sin(a)),y,z-d*pow1(cos(a)))
                ring.append(self.point(shape(*p,a,j) if shape else p))
            if j:self.connect(last,ring)
            elif cap:self.faces.append(ring)
            last=ring
        if cap:self.faces.append(last[::-1])

    def oval(self,centre,r,c,n=14,m=8):
        x,y,z=centre
        self.loft([(y+r[1]*sin(t),r[0]*cos(t),r[2]*cos(t),x,z)
                   for t in [(i/m-.5)*3.105 for i in range(m+1)]],c,n)

    def seam(self,pts,r,c,n=5,flat=1.,steps=2,axis=(1,0,0)):
        self.tint=c
        if isinstance(r,(float,int)):r=[r]*len(pts)
        curve=spline([(*p,size) for p,size in zip(pts,r)],steps)
        path=[V(p[:3]) for p in curve]
        u=V(axis)
        for i,v in enumerate(path):
            f=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
            u=u-f*u.dot(f)
            u=f.orthogonal().normalized() if u.length<.0001 else u.normalized()
            b=f.cross(u)
            r=max(.00005,curve[i][3])
            ring=[self.point(v+r*(u*sin(tau*j/n)+b*flat*cos(tau*j/n))) for j in range(n)]
            if i:self.connect(last,ring)
            else:self.faces.append(ring)
            last=ring
        self.faces.append(last[::-1])

    def weather(self,mesh):
        """Bake local cloth occlusion and raised wear into the dyed vertices."""
        from mathutils.bvhtree import BVHTree
        tree=BVHTree.FromPolygons(self.xyz,self.faces)
        # Fibonacci hemisphere in a tangent frame. Limit reach to the same
        # garment so the silhouette can change without baking a cast shadow.
        rays=[]
        for i in range(16):
            z=sqrt((i+.5)/16)
            r=sqrt(1.-z*z)
            rays.append((r*cos(i*2.4),r*sin(i*2.4),z))
        for i,v in enumerate(mesh.vertices):
            n=v.normal
            if n.length_squared<.5:continue
            u=n.orthogonal().normalized()
            b=n.cross(u)
            start=v.co+n*.0007
            occlusion=0.
            for x,y,z in rays:
                hit=tree.ray_cast(start,x*u+y*b+z*n,.051)[3]
                if hit is not None:occlusion+=1.-hit/.051
            light=max(.31,1.-.82*occlusion/16.)
            x,z,h=v.co
            brass=self.aux[i][0]>.8
            dust=clamp((.31-h)/.225)*(.65+.26*sin(59*x+sin(160*z)))
            if not brass:
                # Elbow scuffs, windward edge of the boot and stained knees.
                rub=clamp((abs(x)-.205)*32.)*clamp(1.-abs(h-1.09)*9.)
                rub+=clamp((z-.062)*25)*clamp(1.-abs(h-.52)*10)
                light*=1.+.31*rub
                # Friction breaks the finish on an exposed ridge. Soil
                # accumulates below the rear hem and under the cuff.
                if self.aux[i][0] in (.1,.42):
                    edge=clamp((light-.78)*4.)
                    height=h/(1.055 if self.hero.male else 1.)
                    fold=clamp(1.-abs(height-.955+.015*sin(31*x))/.07)
                    cuff=clamp((abs(x)-.21)*25)*clamp(1.-abs(height-.925)/.071)
                    rub+=fold*.84+cuff*.98
                    broken=.64+.19*sin(x*116+z*41)+.17*cos(h*166+sin(19*x))
                    dust+=clamp(rub)*broken*(.3+.47*edge)
                    light*=1.+.28*edge*broken*clamp(rub)
            self.colour[i]=tuple(light*(dye*(1.-dust*.35)+dust*soil)
                                  for dye,soil in zip(self.colour[i],(.041,.024,.013)))

    def relax_portrait(self,mesh):
        """Soften creases across the cheeks and philtrum after subdivision.

        Diffuse only the offset along the normal and pin the mouth, nostril
        holes, eyelid margins and ear. This preserves the existing UVs,
        muscle weights and edge loops used for closure.
        """
        positions=[v.co.copy() for v in mesh.vertices]
        neighbours=[[] for _ in positions]
        for edge in mesh.edges:
            a,b=edge.vertices
            neighbours[a].append(b)
            neighbours[b].append(a)
        weights={}
        for v in mesh.vertices:
            x,d,h=positions[v.index]*1000.
            d-=12.
            h-=1599.
            x=abs(x)
            if x>60 or d<73 or h>40 or h< -99:continue
            mobility=clamp((d-73.)/22.)*clamp((60.-x)/8.)
            if x>11 and x<54:mobility*=clamp((abs(h)-7.)/6.)
            if x<26:mobility*=clamp((abs(h+65.)-7.)/7.)
            if x<18:mobility*=clamp((abs(h+41.)-3.)/5.)
            if mobility>0 and neighbours[v.index]:
                weights[v.index]=(v.normal.copy(),mobility)
        for _ in range(3):
            updated=positions.copy()
            for i,(normal,weight) in weights.items():
                centre=positions[i]
                adjacent=neighbours[i]
                avg=sum((positions[j] for j in adjacent),V())/len(adjacent)
                shift=(avg-centre).dot(normal)
                updated[i]=centre+normal*(weight*.62*max(-.00067,min(.00067,shift)))
            positions=updated
        # Refine the tip on the subdivided loops. Only the front surface
        # moves. Preserve both the airway and the nasal sill underneath.
        for v,p in zip(mesh.vertices,positions):
            x,d,h=p*1000.
            r2=((x-.42)/10.8)**2+((h-1564.)/11.6)**2
            if r2<1. and d>135.:
                fade=clamp((d-135.)/6.)*clamp((1.-r2)/.57)
                fade=fade*fade*(3.-2.*fade)
                dome=150.1-.064*(x-.42)**2-.067*(h-1564.)**2
                p.y+=.00079*fade*max(-3.7,min(4.2,dome-d))
            v.co=p
        mesh.update()

    def lip_contour(self,mesh):
        """Finch's subdivided lip loops, in mm from the eye plane.

        Keep the wet edges together. Shape the line of contact with the
        same displacement on both lips and on the inside of the mouth.
        """
        for v in mesh.vertices:
            x,d,h=v.co*1000.
            a=abs(x)
            h-=1600.
            if a>34 or d<104 or abs(h+66)>20:continue
            def pad(u,y,w,r):
                return exp(-((a-u)/w)**2-((h-y)/r)**2)
            fade=clamp((d-104.)/15.)*clamp((34.-a)/7.)*clamp((20.-abs(h+66.))/5.)
            # Taper the corners into the cheek. Relax the sideways pull,
            # especially at the higher corner, without flattening the bow.
            v.co.x-=.001*fade*x*.077*pad(18,-66,16,11)
            seam=(-0.62-.014*x)*pad(19,-65,6,7)+.36*pad(7,-66,4.8,5)-.23*pad(0,-66,3.5,4)
            bow=.58*pad(5,-59,3.4,3.9)-.29*pad(0,-59,2.7,4)
            v.co.z+=.001*fade*(seam+bow+.61*pad(16,-72,9,5))
            # Twin peaks beside the philtrum, a small central tubercle,
            # then a soft roll back onto the chin below the lower lip.
            upper=.94*pad(5,-59,3.5,4.6)-.7*pad(0,-57,2.5,5)+.52*pad(0,-64,5,2.8)
            lower=.88*pad(5,-71,7,3.5)+.28*pad(0,-70,8,4)-1.12*pad(3,-73,16,3.1)+1.86*pad(2,-79,19,4)
            corner=1.25*pad(21,-69,6.1,6)-.75*pad(15,-58,7,6)
            v.co.y+=.001*fade*(upper+lower+corner)
        mesh.update()

    def skin_recesses(self,mesh):
        """Short-range visibility in the final sculpt, including the nostrils.

        Evaluate after subdivision. The lip and lid rims are too thin to
        resolve on the control cage. Exclude the eyeballs, hair and clothes
        so a turn of the head cannot leave their shadow on the skin.
        """
        from mathutils.bvhtree import BVHTree
        tree=BVHTree.FromPolygons([v.co[:] for v in mesh.vertices],
                                  [p.vertices[:] for p in mesh.polygons])
        rays=[]
        for i in range(48):
            z=sqrt((i+.5)/48.)
            r=sqrt(1.-z*z)
            rays.append((r*cos(i*2.4),r*sin(i*2.4),z))
        cavity=[0.]*len(mesh.vertices)
        for v in mesh.vertices:
            n=v.normal
            if n.length_squared<.5:continue
            u=n.orthogonal().normalized()
            b=n.cross(u)
            start=v.co+n*.00016
            blocked=0.
            for x,y,z in rays:
                d=tree.ray_cast(start,x*u+y*b+z*n,.016)[3]
                if d is not None:blocked+=(1.-d/.016)**2
            cavity[v.index]=blocked/len(rays)
        # Red light travels farther through the tissue. Keep the donor
        # blend in alpha and the hairline pigment separate from visibility.
        tint=mesh.color_attributes['Dye'].data
        for corner in mesh.loops:
            v=cavity[corner.vertex_index]
            r,g,b,a=tint[corner.index].color
            tint[corner.index].color=(r*(1.-.68*v),g*(1.-.81*v),b*(1.-.83*v),a)

    def build(self,rig,subdivide=0):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.xyz,[],self.faces)
        mesh.update()
        if self.mat=="Pigment":self.weather(mesh)
        obj=bpy.data.objects.new(self.name,mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent=rig
        mesh.materials.append(self.hero.material(self.mat))
        for name in sorted(set().union(*self.weights)):
            assert name in self.hero.bones,name
            vg=obj.vertex_groups.new(name=name)
            for i,values in enumerate(self.weights):
                if values.get(name,0.)>.00001:vg.add([i],values[name],'REPLACE')
        mesh.uv_layers.new(name='UVMap')
        mesh.uv_layers.new(name='Finish')
        shade=mesh.color_attributes.new('Dye','BYTE_COLOR','CORNER')
        for f in mesh.polygons:
            f.use_smooth=True
            # Cloth coordinates remain in bind space through the skinning pass.
            for corner,idx in enumerate(f.loop_indices):
                j=mesh.loops[idx].vertex_index
                uv=self.corner_uv[f.index][corner] if self.corner_uv else self.uv[j]
                aux=self.aux[j]
                if self.mat=='Pigment':
                    p=self.xyz[j]
                    uv=(p[0],p[2])
                    aux=(aux[0],p[1])
                mesh.uv_layers[0].data[idx].uv=uv
                mesh.uv_layers[1].data[idx].uv=aux
                shade.data[idx].color=tuple(self.colour[j])+(self.opacity.get(j,1.),)
        if self.mat=='Fibre':
            mesh.normals_split_custom_set_from_vertices(self.flow_normals)
        mesh.color_attributes.active_color=shade
        bpy.context.view_layer.objects.active=obj
        obj.select_set(True)
        if subdivide:
            mod=obj.modifiers.new('Sculpt','SUBSURF')
            mod.levels=subdivide
            mod.uv_smooth='PRESERVE_BOUNDARIES'
            bpy.ops.object.modifier_apply(modifier=mod.name)
        if not self.hero.male and self.name in ('Features','Expression'):
            from sculpt import finish
            if self.name=='Features':
                self.relax_portrait(obj.data)
                self.lip_contour(obj.data)
            finish(obj.data,self.name=='Features')
            from definition import refine
            from planes import shape, lashes
            refine(obj)
            shape(obj)
            if self.name=='Expression':
                lashes(bpy.data.objects['Features'],obj)
        if self.name=='Features':
            self.skin_recesses(obj.data)
        bpy.ops.object.vertex_group_limit_total(limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
        obj.modifiers.new('Skin','ARMATURE').object=rig
        obj.select_set(False)
        return obj


class Character:
    def __init__(self,name):
        self.name=name
        self.male=name=='rowan'
        self.meshes=[]
        self.bones={}
        self.materials={}
        self.guides=[]
        self.subdivision={'Features':1,'Eyes':1,'Hands':1}

    def body(self,p):
        x,h,z=p
        if self.male:
            x*=1.014+.067*clamp((h-1.)/.29)
            h*=1.055
            z*=1.04
        return x,-z,h

    def face_space(self,p):
        x,h,z=p
        return (1.078*x,-1.09*z,h+.087) if self.male else (x,-z,h)

    def head(self,p):
        x,z,h=self.face_space(p)
        return (x,z+.012,h-.021)

    def material(self,key):
        if key in self.materials:return self.materials[key]
        m=bpy.data.materials.new(key)
        m.use_nodes=True
        self.materials[key]=m
        tree=m.node_tree
        bsdf=tree.nodes.get('Principled BSDF')
        bsdf.inputs['Roughness'].default_value=.64
        bsdf.inputs['Base Color'].default_value=(1.,1.,1.,1.)
        return m

    def sources(self,original):
        # Blender material previews. Godot uses the same maps with its own shaders.
        for key,m in self.materials.items():
            tree=m.node_tree
            base=tree.nodes.get('Principled BSDF')
            tint=tree.nodes.new('ShaderNodeVertexColor')
            tint.layer_name='Dye'
            tint.location=(-800,120)
            tree.links.new(tint.outputs[0],base.inputs['Base Color'])
            def texture(suffix,y):
                tex=tree.nodes.new('ShaderNodeTexImage')
                tex.image=bpy.data.images.load(str(ASSETS/(self.name+'_'+suffix+'.png')),check_existing=True)
                tex.image.colorspace_settings.name='sRGB' if suffix in ('skin','pigment') else 'Non-Color'
                tex.image.pack()
                tex.location=(-910,y)
                return tex
            if key=='Original':
                if not self.male:
                    texture('pigment',-620).label='Regional colour • skin UV2 (Godot)'
                for i,image in enumerate(original):
                    tex=tree.nodes.new('ShaderNodeTexImage')
                    tex.image=image
                    tex.location=(-740,330-350*i)
                    if i==0:tree.links.new(tex.outputs[0],base.inputs['Base Color'])
                    else:
                        normal=tree.nodes.new('ShaderNodeNormalMap')
                        normal.location=(-335,-180)
                        tree.links.new(tex.outputs[0],normal.inputs['Color'])
                        tree.links.new(normal.outputs[0],base.inputs['Normal'])
            if key=='Complexion':
                tex=texture('skin',370)
                tree.links.new(tex.outputs[0],base.inputs['Base Color'])
                normal=tree.nodes.new('ShaderNodeNormalMap')
                normal.location=(-335,-180)
                tree.links.new(texture('relief',-45).outputs[0],normal.inputs['Color'])
                tree.links.new(normal.outputs[0],base.inputs['Normal'])
                split=tree.nodes.new('ShaderNodeSeparateColor')
                split.location=(-325,100)
                tree.links.new(texture('surface',-410).outputs[0],split.inputs[0])
                tree.links.new(split.outputs[1],base.inputs['Roughness'])
            if key=='Fibre':
                tree.links.new(texture('fibres',-85).outputs['Alpha'],base.inputs['Alpha'])

    def armature(self):
        arm=bpy.data.armatures.new('Returnee')
        rig=bpy.data.objects.new(self.name.title(),arm)
        bpy.context.collection.objects.link(rig)
        bpy.context.view_layer.objects.active=rig
        bpy.ops.object.mode_set(mode='EDIT')
        for name,(pos,parent) in self.bones.items():
            b=arm.edit_bones.new(name)
            b.head=pos
            b.tail=b.head+V((0,0,.015 if pos[2]>1.48 or name[-2:-1].isdigit() else .063))
            if parent:b.parent=arm.edit_bones[parent]
        bpy.ops.object.mode_set(mode='OBJECT')
        for m in self.meshes:
            if m.faces:m.build(rig,self.subdivision.get(m.name,0))
        return rig
