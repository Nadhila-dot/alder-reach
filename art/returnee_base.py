"""Blender rest-pose adapter for 00amza's Beach Girl Bikni lowpoly (CC BY 4.0).
See CREDITS.md. Work in metres, +Y up, -Z forward until writing Blender data.
Read the bind mesh directly. The source animation uses mixed units and scales.
"""
from pathlib import Path
import json
import struct
import tempfile
import bpy
import numpy as np


def read_source(path):
    binary=Path(path).read_bytes()
    size=struct.unpack_from('<I',binary,12)[0]
    doc=json.loads(binary[20:20+size])
    data=binary[28+size:]
    def array(index):
        a=doc['accessors'][index]
        view=doc['bufferViews'][a['bufferView']]
        dtype={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
        count=a['count']*{'VEC3':3,'VEC4':4,'SCALAR':1,'VEC2':2}[a['type']]
        start=view.get('byteOffset',0)+a.get('byteOffset',0)
        return np.frombuffer(data,dtype,count=count,offset=start).reshape(a['count'],-1)

    primitive=doc['meshes'][0]['primitives'][0]
    attrs={k:array(i) for k,i in primitive['attributes'].items()}
    names=[doc['nodes'][i]['name'] for i in doc['skins'][0]['joints']]
    # The exporter stored centimetre targets minus metre positions.
    blink=.01*(array(primitive['targets'][16]['POSITION'])-99.*attrs['POSITION'])
    images=[]
    with tempfile.TemporaryDirectory() as tmp:
        for i,img in enumerate(doc['images']):
            view=doc['bufferViews'][img['bufferView']]
            start=view['byteOffset']
            target=Path(tmp)/('Portrait.png' if i==0 else 'PortraitNormal.jpg')
            target.write_bytes(data[start:start+view['byteLength']])
            image=bpy.data.images.load(str(target))
            image.colorspace_settings.name='sRGB' if i==0 else 'Non-Color'
            image.pack()
            image.filepath='//'+target.name
            images.append(image)
    return attrs,array(primitive['indices']).reshape(-1,3),names,blink,images


def material(name,images,roughness):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    tree=mat.node_tree
    bsdf=tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value=roughness
    for i,image in enumerate(images):
        node=tree.nodes.new('ShaderNodeTexImage')
        node.image=image
        node.location=(-740,250-340*i)
        if i==0:
            tree.links.new(node.outputs[0],bsdf.inputs['Base Color'])
        else:
            normal=tree.nodes.new('ShaderNodeNormalMap')
            normal.location=(-400,-180)
            normal.inputs['Strength'].default_value=.62
            tree.links.new(node.outputs[0],normal.inputs['Color'])
            tree.links.new(normal.outputs[0],bsdf.inputs['Normal'])
    return mat


def clamp(x):
    return min(1.,max(0.,x))


def blend(a,b,t):
    t=clamp(t)
    return {a:1.-t,b:t}


def adapt(p,kind):
    x,y,z=map(float,p)
    # Preserve the source bind silhouette and centre the slightly asymmetric
    # stance under the hips. Only the arms change pose (T to arms down).
    x+=.012
    z=-z-.037
    h=y+.016
    if kind in ('Hands','Arms'):
        side=1 if x>0 else -1
        d=abs(x)
        t=clamp((d-.15)/.105)
        t=t*t*(3.-2.*t)
        a=clamp((d-.174)/.264)
        b=clamp((d-.438)/.224)
        rest_h=1.37-(d-.174)*1.055
        rest_x=.194+.051*a+.021*b+(h-1.402)
        if d<.25:
            # Rotate the shoulder cap gradually from clavicle to deltoid.
            t=max(t,.74*clamp((1.44-h)/.097)*clamp((d-.134)/.036))
        return (x*(1.-t)+side*rest_x*t, h*(1.-t)+rest_h*t,
                z-.035*t+.019*a-.039*b)
    if kind in ('Legs','Feet','Pelvis','Torso'):
        x-=.010*clamp((1.36-h)/.36)
    return x,h,z


def weights(pos,kind,members,blink):
    x,y,z=pos
    s='L' if x>0. else 'R'
    if kind=='Hair':
        if y>1.532:return {'Head':1.}
        if y>1.394:return blend('Head','Tail',(1.532-y)/.138)
        return blend('Tail','Tip',(1.394-y)/.21)
    if kind=='Iris':return {'Eye'+s:1.}
    if y>1.503 and kind=='Portrait':
        # Reconstruct the asymmetric bilateral blink using two signed offsets.
        dy=float(blink[1])
        if abs(dy)>.0001:
            return blend('Head','Lid'+s if dy<0 else 'Lower'+s,abs(dy)/(.013 if dy<0 else .002))
        return {'Head':1.}
    if kind in ('Hands','Arms'):
        if y<.868:
            out={}
            for name,w in members:
                key=name.split('_')[1]
                group=key+s if key[-1].isdigit() and key[:-1] in DIGITS else 'Hand'+s
                out[group]=out.get(group,0.)+float(w)
            return out
        if y<.91:return blend('Hand'+s,'Elbow'+s,(y-.855)/.052)
        if y<1.18:return blend('Elbow'+s,'Arm'+s,(y-1.01)/.11)
        return blend('Arm'+s,'Chest',clamp((y-1.31)/.086)*clamp((.219-abs(x))/.082))
    if kind in ('Legs','Feet','Pelvis'):
        if y<.21:return blend('Foot'+s,'Knee'+s,(y-.10)/.06)
        if y<.62:return blend('Knee'+s,'Hip'+s,(y-.434)/.123)
        return blend('Hip'+s,'Hips',(y-.81)/.116)
    if y>1.457:return blend('Neck','Head',(y-1.457)/.055)
    if y>1.36:return blend('Chest','Neck',(y-1.399)/.061)
    if y>1.13:return blend('Spine','Chest',(y-1.13)/.16)
    return blend('Hips','Spine',(y-.99)/.14)


DIGITS=['Thumb','Index','Mid','Ring','Pinky']


def regions(count,triangles):
    # Identify connected UV islands once on the original file. These indices
    # are the highest source vertex id on each island, stable across Blender versions.
    parent=list(range(count))
    def find(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]]
            i=parent[i]
        return i
    for a,b,c in triangles.tolist():
        for v in [b,c]:parent[find(v)]=find(a)
    maxima={}
    for i in range(count):maxima[find(i)]=i
    return [maxima[find(i)] for i in range(count)]


def load(path,bones):
    attrs,tris,names,blink,images=read_source(path)
    raw=attrs['POSITION']
    uv=attrs['TEXCOORD_0']
    ids=regions(len(raw),tris)
    labels={}
    for key,region in [('Legs',[8748,7341]),('Feet',[8844,8883]),('Pelvis',[8864,8882]),
                       ('Arms',[8884,8839]),('Hands',[6120,9573,9572,6114]),
                       ('Hair',[5285,4762]),('Iris',[1570,1405]),('Torso',[8885,8853])]:
        for i in region:labels[i]=key
    assert ids.count(5285)==1000 and ids.count(5376)==740, 'Use the original 00amza GLB'
    kinds=[labels.get(i,'Portrait') for i in ids]
    coords=[adapt(p,kind) for p,kind in zip(raw,kinds)]
    groups=[]
    for i,(joints,values) in enumerate(zip(attrs['JOINTS_0'],attrs['WEIGHTS_0'])):
        groups.append(weights(coords[i],kinds[i],[(names[j],w) for j,w in zip(joints,values) if w>0],blink[i]))
    for k,s in [(-1,'R'),(1,'L')]:
        bones['Eye'+s]=((k*.032,1.621,-.092),'Head')
        bones['Lid'+s]=((k*.032,1.621,-.105),'Head')
        bones['Lower'+s]=((k*.032,1.615,-.105),'Head')
        for digit in DIGITS:
            for i in range(1,4):
                name=digit+str(i)+s
                points=[p for p,g in zip(coords,groups) if g.get(name,0.)>.24]
                x,y,z=np.mean(points,axis=0)
                bones[name]=((x,y+.011,z),'Hand'+s if i==1 else digit+str(i-1)+s)
    for key,at,parent in [('Tail',(0,1.518,.086),'Head'),('Tip',(0,1.33,.151),'Tail')]:
        bones[key]=(at,parent)
    # The reference mesh includes the original torso. Pair UV duplicates by
    # bind position before the rest-pose conversion, including shoulder joins.
    shared={}
    seam=[]
    for i,p in enumerate(raw):
        key=tuple(np.rint(p*1e5))
        if key not in shared or kinds[i] in ('Arms','Pelvis','Hair'):
            shared[key]=i
        seam.append(key)
    return coords,tris,uv,groups,kinds,[shared[key] for key in seam],images


def template(base,materials):
    """Complete reference, including original UV seams. Hidden from export."""
    coords,tris,uv,groups,kinds,seam,_=base
    section='BodyTemplate'
    coords=[coords[i] for i in seam]
    groups=[groups[i] for i in seam]
    lookup={}
    points=[]
    faces=[]
    faces_uv=[]
    weights=[]
    finish=[]
    for tri in tris:
        kind=kinds[tri[0]]
        ids=[]
        for index in tri[::-1]:
            x,h,z=coords[index]
            key=tuple(np.round((x,h,z),6))
            if key not in lookup:
                lookup[key]=len(points)
                points.append((x,-z,h))
                weights.append(groups[index])
            ids.append(lookup[key])
        if len(set(ids))<3:continue
        faces.append(ids)
        faces_uv.append([(u,1.-v) for u,v in uv[tri[::-1]]])
        finish.append(kind if kind in ['Hair','Iris'] else 'Portrait')
    mesh=bpy.data.meshes.new(section)
    mesh.from_pydata(points,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(section,mesh)
    bpy.context.collection.objects.link(obj)
    for name in sorted(set().union(*weights)):
        vg=obj.vertex_groups.new(name=name)
        for i,group in enumerate(weights):
            if group.get(name,0.)>0:vg.add([i],group[name],'REPLACE')
    for mat in materials.values():mesh.materials.append(mat)
    mesh.uv_layers.new(name='Grain')
    for f,tex,mode in zip(mesh.polygons,faces_uv,finish):
        f.use_smooth=True
        f.material_index=list(materials).index(mode)
        for i,t in zip(f.loop_indices,tex):
            mesh.uv_layers[0].data[i].uv=t
    return obj
