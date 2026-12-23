"""Render the pocket compass. Godot pivots its hand about the centre pixel."""
from math import sin, cos, tau
import bpy
import instruments as dial
from instruments import turn, mesh, brass, bronze, steel, light, scene, root

scene.render.resolution_x = scene.render.resolution_y = 1024
scene.cycles.samples = 20
dial.font = bpy.data.fonts.load(str(root / "fonts/ebgaramond.ttf"))
face = dial.surface("Sea glass", "07161a", "234044", .08, .56, .13, .46)
gold = dial.surface("Gold leaf", "b17e43", "f9dea2", .32, .54, .09, .67)
foil = dial.surface("Rose shadows", "493322", "a97745", .46, .59, .16, .46)
ivory = dial.surface("Ivory", "ead4ac", "fff3d5", .09, .61, .08, .8)

# Suspension ring and knurled crown tucked behind the rolled brass rim.
bpy.ops.mesh.primitive_torus_add(location=(0, 90, 11), major_radius=10.5, minor_radius=2.5)
bpy.context.object.data.materials.append(brass)
for y, radius, height, mat in [(77, 8, 6, bronze), (81, 7, 4, brass), (84, 8, 2, brass)]:
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=radius, depth=height,
                                       location=(0, y, 12), rotation=(tau/4, 0, 0))
    obj = bpy.context.object
    obj.data.materials.append(mat)
    bevel = obj.modifiers.new("Lip", "BEVEL")
    bevel.width, bevel.segments = .7, 3

turn(bronze, 0, 0, [(76, 6), (79, 7), (80, 9), (80, 18), (79.5, 20), (78, 21), (72, 20)])
turn(brass, 0, 0, [(79.5, 18), (79.5, 21), (79, 22), (78, 22.6), (77, 22.6),
                    (76, 21.8), (75.5, 21), (75, 21), (74, 22), (72, 23.7),
                    (70, 24.1), (69, 24), (68, 23.6), (67, 22.5), (66.5, 20)])
turn(steel, 0, 0, [(66.9, 21.5), (66, 21), (65, 20)])
turn(face, 0, 0, [(66, 20), (.001, 20)])
turn(dial.glass, 0, 0, [(65*f, 21+2*(1-f*f)) for f in [1-i/32 for i in range(33)]])

# Concentric hairlines, minute graduations and a sixteen-point split rose.
for r, w in [(63, .46), (56, .6), (54.5, .22), (28, .4), (25, .22), (13, .65)]:
    turn(gold, 0, 0, [(r+w, 20.02), (r, 20.02)])
for i in range(120):
    a = i*tau/120
    u, v = cos(a), sin(a)
    w = .55 if i%5 == 0 else .21
    inner = 56 if i%5 == 0 else 59
    verts = [(r*u-d*v, r*v+d*u, 20.04) for r in (inner, 63) for d in (-w, w)]
    mesh("Graduation", gold, verts, [(0, 2, 3, 1)])
for i in range(16):
    a = i*tau/16
    u, v = cos(a), sin(a)
    length = 26 if i%2 else (42 if i%4 else 36)
    for side, mat in [(-1, foil), (1, gold)]:
        w = side*(2.7 if i%2 else 5)
        z = 20.05 if i%2 else 20.06
        mesh("Wind", mat, [(0, 0, z), (11*u-w*v, 11*v+w*u, z), (length*u, length*v, z)], [(0, 1, 2)])
for i, letter in enumerate("NESW"):
    a = i*tau/4
    dial.lettering(letter, 45*sin(a), -45*cos(a), 14, ivory)

light((-102, 124, 250), (0, 0, 12), 875000, 230, 95, (1., .91, .77))
light((180, -110, 112), (0, 0, 12), 380000, 80, 165, (1., .77, .53))
light((115, 93, 240), (0, 0, 12), 290000, 35, 180, (.78, .9, 1.))
bpy.ops.object.camera_add(location=(0, 0, 360))
scene.camera = bpy.context.object
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 212.
scene.render.filepath = str(root / "assets/field/compass.png")
bpy.ops.render.render(write_still=True)
