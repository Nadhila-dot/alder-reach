"""Render the game GLB in Blender 4.5 at the exact pose captured by character_portrait.gd.
Usage: python art/characters/atlas/portrait.py <capture directory> [--clay] [--first]
"""
from pathlib import Path
import sys, math, json, struct, hashlib
import bpy
import numpy as np
from mathutils import Vector, Quaternion
from lenses import VIEWS

folder=Path(sys.argv[1]).resolve()
clay='--clay' in sys.argv
assets=Path(__file__).resolve().parents[3]/'assets/characters'
source=Path(sys.argv[sys.argv.index('--mesh')+1]) if '--mesh' in sys.argv else assets/'finch.glb'
payload=source.read_bytes()
pose=json.loads((folder/'pose.json').read_text())
size,tag=struct.unpack_from('<II',payload,12)
assert tag==0x4e4f534a
doc=json.loads(payload[20:20+size])
def values(key):
    a=doc['accessors'][key]
    b=doc['bufferViews'][a['bufferView']]
    assert 'byteStride' not in b and 'sparse' not in a
    dtype={5121:'B',5123:'<u2',5126:'<f4'}[a['componentType']]
    width=1 if a['type']=='SCALAR' else int(a['type'][-1])
    address=28+size+b.get('byteOffset',0)+a.get('byteOffset',0)
    arr=np.frombuffer(payload,dtype,count=a['count']*width,offset=address).reshape(-1,width)
    return arr/np.iinfo(dtype).max if a.get('normalized') else arr

bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.render.threads_mode='FIXED'
scene.render.threads=4
scene.render.resolution_x=scene.render.resolution_y=724
scene.render.resolution_percentage=100
scene.cycles.samples=9 if clay else 15
scene.cycles.max_bounces=2
scene.cycles.transparent_max_bounces=90
scene.cycles.use_denoising=True
scene.view_settings.view_transform='Standard'
scene.render.image_settings.file_format='PNG'
scene.world=bpy.data.worlds.new('Studio')
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.32,.32,.32,1.)
sky=scene.world.node_tree
ray=sky.nodes.new("ShaderNodeLightPath")
mix=sky.nodes.new('ShaderNodeMixRGB')
mix.inputs[1].default_value=(.32,.32,.32,1.)
mix.inputs[2].default_value=(.171,.171,.171,1.)
sky.links.new(ray.outputs['Is Camera Ray'],mix.inputs[0])
sky.links.new(mix.outputs[0],sky.nodes['Background'].inputs[0])

def add(name,data):
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    return obj

def attribute(mesh,name,data):
    layer=mesh.color_attributes.new(name=name,type='FLOAT_COLOR',domain='POINT')
    layer.data.foreach_set('color',data.astype('f').ravel())

def smooth(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)

def material(mesh,name,uv,finish,dye):
    m=bpy.data.materials.new(name)
    mesh.materials.append(m)
    m.use_nodes=True
    tree=m.node_tree
    new=lambda t:tree.nodes.new('ShaderNode'+t)
    bs=tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.73
    if clay:
        bs.inputs['Base Color'].default_value=(.32,.32,.32,1.)
        return
    def wire(sock,inp):
        if isinstance(sock,bpy.types.NodeSocket):tree.links.new(sock,inp)
        else:inp.default_value=sock
    def mix(a,b,f=1.,op='MULTIPLY'):
        n=new('MixRGB')
        n.blend_type=op
        for i,s in enumerate([f,a,b]):wire(s,n.inputs[i])
        return n.outputs[0]
    def tex(filename,layer,linear=False):
        n=new('TexImage')
        n.image=bpy.data.images.load(str(assets/filename),check_existing=True)
        if linear:n.image.colorspace_settings.name='Non-Color'
        v=new('UVMap')
        v.uv_map=layer
        wire(v.outputs[0],n.inputs[0])
        return n.outputs
    def attr(key):
        a=new('Attribute')
        a.attribute_name=key
        return a.outputs[0]
    attribute(mesh,'Dye',dye)
    c=attr('Dye')
    if name=='Features':
        x=(finish[:,0]-.5)*200
        a=abs(x)
        y=(.4375-finish[:,1])*320
        d=(uv[:,1]-.34)*235
        clear=smooth((a-4)/5)*smooth((58-a)/9)*smooth((y+14)/6)*smooth((43-y)/11)
        safe=smooth((61-a)/18)*smooth((y+57)/10)*smooth((56-y)/15)
        chart=np.column_stack((.502-.0081*x,(.377-.00612*y)))
        set_uv(mesh,'Pigment',chart)
        lip_y=y+67.6
        bow=smooth((6-abs(a-5.15))/5.67)
        taper=np.maximum(0,1-(a/21.9)**1.92)
        lip=smooth((1.05-np.maximum(lip_y-(7.92+1.96*bow)*taper,-lip_y-12.15*taper))/1.89)*smooth((22-a)/4)
        lining=smooth((129.7-.021*a*a-d)/4.3)*smooth((24-a)/5)*smooth((4.5-abs(lip_y))/2.5)
        lash=np.maximum(0,(uv[:,0]-.5)/.42)
        brow=y-11.8-6.9*np.sin(np.clip((a-12)*.051,0,2.1))+3*smooth((a-43)/10)
        bed=smooth((3.9-abs(brow))/2.65)*smooth((a-10)/6)*smooth((53-a)/13)
        attribute(mesh,'Zone',np.column_stack((.34*safe*(1-clear),safe*(.324-.324*clear),lip,np.ones(len(a))))*dye[:,3,None])
        attribute(mesh,'Fold',np.column_stack((np.maximum(.94*lash,lining),.52*bed,smooth(-lip_y/5),np.ones(len(a))))*dye[:,3,None])
        z=new('SeparateXYZ');wire(attr('Zone'),z.inputs[0])
        f=new('SeparateXYZ');wire(attr('Fold'),f.inputs[0])
        pigment=tex('finch_pigment.png','Pigment')[0]
        c=mix((.394,.219,.175,1),tex('finch_skin.png','Finish')[0],z.outputs[0],'MIX')
        c=mix(c,pigment,z.outputs[1],'MIX')
        rose=mix((.252,.078,.063,1),(.336,.093,.084,1),f.outputs[2],'MIX')
        c=mix(c,rose,z.outputs[2],'MIX')
        c=mix(c,(.022,.009,.005,1),f.outputs[0],'MIX')
        c=mix(c,(.073,.038,.022,1),f.outputs[1],'MIX')
        c=mix(c,(.55,.632,.68,1))
        set_uv(mesh,'Pores',np.column_stack((.5+x/180,.4375-y/180)))
        detail=tex('finch_detail.png','Pores',True)[0]
        bump=new('Bump')
        wire(detail,bump.inputs['Height'])
        wire(.00021,bump.inputs['Distance'])
        wire(.41,bump.inputs['Strength'])
        wire(bump.outputs[0],bs.inputs['Normal'])
        rough=new('SeparateXYZ')
        wire(tex('finch_surface.png','Finish',True)[0],rough.inputs[0])
        wire(mix(rough.outputs[1],(.36,.36,.36,1),z.outputs[2],'MIX'),bs.inputs['Roughness'])
        wire(.21,bs.inputs['Specular IOR Level'])
        wire(.135,bs.inputs['Subsurface Weight'])
        wire(.002,bs.inputs['Subsurface Scale'])
    elif name=='Eyes':
        uv2=new('UVMap');uv2.uv_map='Finish'
        n=new('VectorMath');n.operation='DISTANCE'
        wire(uv2.outputs[0],n.inputs[0]);wire((.5,.5,0),n.inputs[1])
        ramp=new('ValToRGB')
        wire(n.outputs[1],ramp.inputs[0])
        r=ramp.color_ramp;r.elements.remove(r.elements[1])
        r.elements[0].color=(.002,.001,.001,1)
        for pos,col in [(.171,(.002,.001,.001)),(.206,(.122,.098,.046)),(.31,(.066,.102,.083)),(.43,(.016,.022,.022)),(.46,(.009,.013,.012)),(.501,(.22,.2,.184)),(1.,(.169,.071,.06))]:
            r.elements.new(pos).color=(*col,1)
        c=ramp.outputs[0]
        wire(.149,bs.inputs['Roughness'])
        wire(.27,bs.inputs['Coat Weight'])
    elif name.startswith('Groom'):
        fibre=tex('finch_fibres.png','UVMap',True)
        wire(fibre[1],bs.inputs['Alpha'])
        c=mix(c,fibre[0],.32)
        wire(c,bs.inputs['Emission Color'])
        wire(.17,bs.inputs['Emission Strength'])
        wire(.54,bs.inputs['Roughness'])
        wire(.17,bs.inputs['Specular IOR Level'])
    elif name=='Outfit':
        c=mix(c,tex('wear.png','UVMap',True)[0],.27)
    else:
        wire(.51,bs.inputs['Roughness'])
    wire(c,bs.inputs['Base Color'])

def set_uv(mesh,key,coords):
    layer=mesh.uv_layers.new(name=key,do_init=False)
    index=np.empty(len(mesh.loops),np.int32)
    mesh.loops.foreach_get('vertex_index',index)
    v=coords[index].astype('f')
    v[:,1]=1-v[:,1]
    layer.data.foreach_set('uv',v.ravel())

# Read the indexed game triangles, joint weights and split normals directly.
# Pose matrices already contain inverse rest and the inverse animated skull.
R=np.array([[1,0,0],[0,0,1],[0,-1,0]])
for obj in doc['nodes']:
    if 'mesh' not in obj:continue
    name=obj['name']
    if name in ('Hands','Expression') or (clay and name not in ('Features','Eyes','FinchDetail')):continue
    assert not any(k in obj for k in ('matrix','translation','scale','rotation'))
    joints=doc['skins'][obj['skin']]['joints']
    mats=np.array([pose[doc['nodes'][k]['name']] for k in joints])
    prim,=doc['meshes'][obj['mesh']]['primitives']
    attrs={k:values(v) for k,v in prim['attributes'].items()}
    w=attrs['WEIGHTS_0']
    assert np.allclose(w.sum(1),1.,atol=.0001)
    move=np.einsum('ij,ijkl->ikl',w,mats[attrs['JOINTS_0']])
    co=np.einsum('ijk,ik->ij',move[:,:,:3],attrs['POSITION'])+move[:,:,3]
    normals=np.einsum('ijk,ik->ij',move[:,:,:3],attrs['NORMAL'])@R
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata((co@R).tolist(),[],values(prim['indices']).reshape(-1,3).tolist())
    add(name,mesh)
    mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),bool))
    mesh.normals_split_custom_set_from_vertices(normals.tolist())
    uv,finish=attrs['TEXCOORD_0'],attrs['TEXCOORD_1']
    set_uv(mesh,'UVMap',uv)
    set_uv(mesh,'Finish',finish)
    material(mesh,name,uv,finish,attrs['COLOR_0'])

for i,(direction,power) in enumerate([((.53,.53,.5),1.07),((-.56,.36,.23),.38),((-.3,-.27,.23),.52)]):
    light=bpy.data.lights.new(f'Sun{i}',type='SUN')
    light.energy=power*math.pi
    light.angle=math.radians(4)
    lamp=add(light.name,light)
    lamp.rotation_euler=Vector(direction).to_track_quat('Z','Y').to_euler()
cam=add('Lens',bpy.data.cameras.new('Lens'))
cam.data.angle=math.radians(11.78)
scene.camera=cam
kind='clay' if clay else 'studio'
(folder/(kind+'-glb.sha256')).write_text(hashlib.sha256(payload).hexdigest()+'\n')
for i,(yaw,x,z,d,roll,_) in enumerate(VIEWS[:3]):
    center=Vector((x,d,z))
    cam.location=center+Vector((-math.sin(yaw),math.cos(yaw),0))*1.445
    rot=(center-cam.location).to_track_quat('-Z','Y')@Quaternion((0,0,1),roll)
    cam.rotation_euler=rot.to_euler()
    if clay:
        from portrait_measure import measure
        bpy.context.view_layer.update()
        measure(folder,scene,cam,i)
    if '--measure' in sys.argv:continue
    scene.render.filepath=str(folder/f'cycles-{kind}{i}.png')
    bpy.ops.render.render(write_still=True)
    if '--first' in sys.argv:break
