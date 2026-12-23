"""Bake the cab instruments for the HUD. Run with Blender 4.5 bpy.
Two 344 by 196 unit sheets share a camera. exploration.gd positions
the dials and four coupling nuts independently at the player's HUD scale.
"""
from math import cos, sin, radians, tau
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.max_bounces = 4
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.image_settings.color_mode = 'RGBA'
scene.render.resolution_x, scene.render.resolution_y = 1720, 980
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.world = bpy.data.worlds.new('Skylight')
scene.world.color = (.22, .25, .29)
rand = Random(28)


def rgb(s):
    return tuple((x / 255)**2.2 for x in bytes.fromhex(s)) + (1,)


def surface(name, dark, bright, metal, roughness, grain, scale):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    shader = nodes.get('Principled BSDF')
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Roughness'].default_value = roughness
    coords = nodes.new('ShaderNodeNewGeometry')
    noise = nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = scale
    noise.inputs['Detail'].default_value = 6.
    noise.inputs['Roughness'].default_value = .7
    link(coords.outputs['Position'], noise.inputs['Vector'])
    ramp = nodes.new('ShaderNodeValToRGB')
    for stop, colour, pos in zip(ramp.color_ramp.elements, [dark, bright], [.29, .67]):
        stop.position, stop.color = pos, rgb(colour)
    link(noise.outputs['Fac'], ramp.inputs[0])
    link(ramp.outputs[0], shader.inputs['Base Color'])
    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = grain
    bump.inputs['Distance'].default_value = .18
    link(noise.outputs['Fac'], bump.inputs['Height'])
    link(bump.outputs[0], shader.inputs['Normal'])
    return mat


iron = surface('Cast iron', '101217', '404042', .62, .46, .48, 1.1)
brass = surface('Drawn brass', '634226', 'e7ba70', .92, .28, .19, .36)
bronze = surface('Patina', '382b21', '957044', .84, .34, .32, .53)
nickel = surface('Nickel', '464b4e', 'd9d5cc', .89, .26, .18, .35)
copper = surface('Union tube', '572819', 'c37842', .88, .29, .16, .32)
steel = surface('Blued steel', '191719', '6d6860', .9, .31, .21, .5)
enamel = surface('Porcelain', 'bbab8f', 'f8f2de', .01, .7, .06, .14)
ink = surface('Ink', '100e0d', '282322', 0, .94, 0, .5)
red = surface('Oxide', '6f1a10', 'b34222', .05, .78, 0, .6)
glass = bpy.data.materials.new('Glass')
glass.use_nodes = True
nodes = glass.node_tree.nodes
link = glass.node_tree.links.new
clear = nodes.new('ShaderNodeBsdfTransparent')
reflection = nodes.new('ShaderNodeBsdfGlossy')
reflection.inputs['Roughness'].default_value = .105
mix = nodes.new('ShaderNodeMixShader')
mix.inputs[0].default_value = .035
link(clear.outputs[0],mix.inputs[1])
link(reflection.outputs[0],mix.inputs[2])
link(mix.outputs[0],nodes['Material Output'].inputs[0])

font = bpy.data.fonts.load(str(root / 'fonts/barlowcondensed.ttf'))


def mesh(name, material, verts, faces, smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.materials.append(material)
    for poly in data.polygons:
        poly.use_smooth = smooth
    item = bpy.data.objects.new(name, data)
    scene.collection.objects.link(item)
    return item


def turn(mat, x, y, section, n=192):
    # Radius, depth pairs tracing the outside, rolled front lip and inside bore.
    verts = [(x+r*cos(i*tau/n), -y+r*sin(i*tau/n), z) for r,z in section for i in range(n)]
    faces = [(j*n+i, j*n+(i+1)%n, (j+1)*n+(i+1)%n, (j+1)*n+i)
             for j in range(len(section)-1) for i in range(n)]
    mesh(mat.name, mat, verts, faces, True)


def box(mat, x, y, z, width, height, depth, edge=0., angle=0.):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x,-y,z))
    obj = bpy.context.object
    obj.dimensions = (width, height, depth)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = angle
    obj.data.materials.append(mat)
    if edge:
        bevel = obj.modifiers.new('Machined edge','BEVEL')
        bevel.width, bevel.segments = edge, 3


def bolt(x, y, z, r):
    turn(steel, x, y, [(r,z-.7),(r,z),(.85*r,z+.25),(.64*r,z+.4),(.01,z+.4)], 32)
    box(ink,x,y,z+.43,r*1.66,.21*r,.08,angle=rand.uniform(-1.5,1.5))


def lettering(s, x, y, height, material=ink):
    data = bpy.data.curves.new(s,'FONT')
    data.body, data.font = str(s), font
    data.align_x, data.align_y = 'CENTER','CENTER'
    data.resolution_u = 5
    data.materials.append(material)
    obj = bpy.data.objects.new(str(s),data)
    scene.collection.objects.link(obj)
    obj.location = (x,-y,20.08)
    # The condensed typeface has a 70% cap height.
    data.size = height / .7


def scale(x,y,r,start,sweep,steps,major,labels,low=0,large=False,limit=None):
    # Print the fine double-track scale into the porcelain before lighting.
    for radius in (r,r-(4.6 if large else 3.)):
        points=[]
        for i in range(241):
            a = radians(start+sweep*i/240)
            for side in [-.25,.25]:
                points.append((x+(radius+side)*cos(a),-y-(radius+side)*sin(a),20.04))
        mesh('Track',ink,points,[(i,i+2,i+3,i+1) for i in range(0,480,2)])
    for i in range(steps+1):
        a = radians(start+sweep*i/steps)
        u,v = cos(a),sin(a)
        long = i%major==0
        length = (8.1 if large else 5.) if long else (4.6 if large else 3.)
        width = (1.25 if large else 1.) if long else .52
        colour = red if i/steps<low or (i==limit) else ink
        ends = [r-length,r+(1.35 if long else 0.)]
        pts = [(x+d*u-w*v,-y-d*v-w*u,20.06) for d in ends for w in (-width/2,width/2)]
        mesh('Graduation', colour, pts, [(0,1,3,2)])
        if long:
            d = r-(15. if large else 10.)
            lettering(str(labels[i//major]),x+d*u,y+d*v,10.6 if large else 6.3)


def gauge(x,y,r,mat):
    # Behind the turned bezel sit a separate cast flange and a thin glass gasket.
    turn(iron,x,y,[(r-2,3),(r,4),(r,7),(r-.5,7.8),(r-1.5,8),(r-1.8,9),(r-2,20),
                   (r-2.8,21),(r-5,21),(r-6,19)])
    k=r/80 if r>50 else .66
    def bezel(m,p):
        turn(m,x,y,[(r-d*k,20+z*k) for d,z in p])
    bezel(mat,[(2.,-5),(2.,1),(2.15,2.3),(2.6,3.3),(3.2,3.8),(4,4.1),(4.6,4),
               (4.9,3.4),(5.4,3.45),(5.8,3.9),(7.8,3.86),(8.4,3.6),(9.4,2.7),(10.,.45)])
    bezel(bronze,[(9.8,1),(10.,1.25),(10.5,1.25),(11.,.2),(11.,-.7)])
    bezel(iron,[(10.8,.8),(11.3,.5),(11.4,-.3)])
    turn(enamel,x,y,[(r-9*k,20),(.001,20)])
    # A shallow dome catches a reflection of the cab window. A single
    # transparent surface avoids changing the apparent graduation positions.
    aperture = r-10.6*k
    turn(glass,x,y,[(aperture*f,20.6+2.5*k*(1-f*f)) for f in [1-i/32 for i in range(33)]])
    for angle in (36,144,216,324) if r>50 else (24,204):
        a = radians(angle)
        bolt(x+(r-6.75*k)*cos(a),y+(r-6.75*k)*sin(a),23.85 if r>50 else 22.53,1.65*k)


def coupling(x,y,rim,metal):
    # Side view of a short pipe with a hexagonal union and crimped collars.
    for start,end,r,mat,sides in [(-13,13,4,metal,24),(-9,-6,6,rim,24),(-5,5,7.6,rim,6),(6,9,6,rim,24)]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=r, depth=end-start,
                                           location=(x+(start+end)*.5,-y,10),rotation=(.13,tau/4,0))
        ob = bpy.context.object
        ob.data.materials.append(mat)
        bevel=ob.modifiers.new('Fillet','BEVEL')
        bevel.width,bevel.segments=.45,2


def instruments(offset, truck):
    rim = nickel if truck else brass
    gauge(offset+82,89,80,rim)
    scale(offset+82,89,62,125,290,50,5,range(0,101,10) if truck else range(0,51,5),
          large=True,limit=45 if truck else 35)
    lettering('km/h',offset+82,74,9.)
    lettering('RANGE' if truck else 'REGULATOR',offset+82,109,6.6)
    window = 26 if truck else 39
    box(rim,offset+82,124,20.25,window,16,.8,.35)
    box(ink,offset+82,124,20.71,window-2,14,.35,.14)
    if not truck:
        for x in [70,78,86]:
            box(steel,offset+x,124,20.94,7.5,13,.45,.2)
    coupling(offset+82,183,rim,steel if truck else copper)
    rail = [('STEAM',32,8,[0,40,80,120,160],.25),
            ('WATER',20,5,[0,25,50,75,100],.10),
            ('FIRE',20,5,[0,25,50,75,100],0),
            ('COAL',12,3,[0,3,6,9,12],1/12)]
    road = [('WHEEL',24,6,[0,150,300,450,600],0),
            ('STEER',20,5,['L','',0,'','R'],0),
            ('PITCH',24,6,[-90,-45,0,45,90],0),
            ('ROLL',24,6,['L',45,0,45,'R'],0)]
    for i,(title,count,interval,numbers,low) in enumerate(road if truck else rail):
        x,y = offset+210+86*(i%2), 45+89*(i//2)
        gauge(x,y,41.5,rim if truck or i in (0,3) else bronze)
        scale(x,y-2,30,161,218,count,interval,numbers,low)
        lettering(title,x,y+11,7.7)


def light(pos, target, energy, width, height, tint):
    bpy.ops.object.light_add(type='AREA',location=pos)
    ob=bpy.context.object
    ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
    ob.data.shape='RECTANGLE'
    ob.data.energy,ob.data.size,ob.data.size_y=energy,width,height
    ob.data.color=tint


if __name__ == "__main__":
    instruments(0,False)
    instruments(400,True)
    light((158,-36,355),(192,-98,15),70000,154,20,(.76,.87,1.))
    light((95,120,300),(150,-95,0),1950000,370,130,(1.,.91,.79))
    light((460,-75,170),(220,-60,10),430000,50,240,(.79,.88,1.))
    light((-130,-260,150),(100,-90,10),520000,140,60,(1.,.79,.56))
    bpy.ops.object.camera_add(location=(172,-98,560))
    scene.camera=bpy.context.object
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=344.
    scene.camera.data.clip_end=1000
    for filename in ('steam_dial.png','truck_dial.png'):
        scene.render.filepath=str(root / 'assets/field' / filename)
        if '--truck-only' not in sys.argv or filename == 'truck_dial.png':
            bpy.ops.render.render(write_still=True)
        for obj in scene.objects:
            if obj.type in ('CAMERA','LIGHT'):
                obj.location.x+=400
