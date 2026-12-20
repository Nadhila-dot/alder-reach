"""Finch facial details in final head coordinates, millimetres from Z=1.60 m."""
from math import sin, cos, copysign, tau
import bmesh
import numpy as np
from sculpt import ramp, fair, patch


def dentition(obj):
    """Fit independent crowns after the skin warp. Lower row follows Jaw."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    weights = bm.verts.layers.deform.verify()
    dye = bm.loops.layers.color['Dye']
    tint = {}

    def surface(points, reverse):
        face = bm.faces.new(points[::-1] if reverse else points)
        face.smooth = True
        for loop in face.loops:
            loop[dye] = tint[loop.vert]

    # Distance from centre, half-width, edge height, facial depth, crown height.
    rows = {
        'Head': [(4.02,4.00,-68.49,128.81,9.8), (11.1,3.03,-67.65,126.7,8.5),
                 (16.65,2.65,-67.88,120.7,9.1), (21.12,2.12,-66.48,114.1,8.)],
        'Jaw': [(2.88,2.81,-68.9,126.4,8.1), (8.58,2.89,-68.9,124.3,8.2),
                (14.22,2.83,-68.6,119.,8.6), (19.12,2.16,-68.9,113.,7.6)]}
    # Set both arches behind the labial contact line, preserving the bite.
    setback = 2.36
    for bone, row in rows.items():
        group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
        up = 1 if bone == 'Head' else -1
        for sign in (-1, 1):
            for k,(x,width,edge,front,height) in enumerate(row):
                # A thin cutting edge, convex labial surface and rounded neck.
                for j,(t,w,thickness,advance) in enumerate([
                        (0,.77,.29,-.55),(.032,.94,.68,-.11),(.11,.99,1.02,.10),
                        (.36,1,1.68,.32),(.66,.96,2.28,.02),(.93,.78,2.16,-.69),
                        (1,.63,1.72,-1.09)]):
                    ring = []
                    for i in range(16):
                        theta = tau*i/16
                        u = copysign(abs(sin(theta))**.63,sin(theta))
                        v = copysign(abs(cos(theta))**.55,cos(theta))
                        offset = width*w*u
                        bevel = (.43+.12*u)*u**6 + (.92*u*u if k==2 else 0)
                        h = edge + up*(height*t+bevel*(1-t)**3)+.077*sign
                        d = front-setback+advance-thickness*(1-v)-offset*(.13+.29*k)-.19*u*u
                        vert = bm.verts.new((sign*(x+offset)*.001,d*.001,1.6+h*.001))
                        vert[weights][group.index] = 1.
                        # BMesh byte colours use sRGB. Darken interproximal edges.
                        light = (.54,.30,.24,.17)[k]*(.74+.26*v)*(1-.25*u**6)
                        light *= (1-.59*t)*(.55 if up<0 else 1.)
                        tint[vert] = (light,light*.948,light*.87,1.)
                        ring.append(vert)
                    if j:
                        for i in range(16):
                            surface([last[i-1],last[i],ring[i],ring[i-1]], sign*up>0)
                    else:
                        surface(ring,sign*up<0)
                    last = ring
                surface(last,sign*up>0)
    bm.to_mesh(obj.data)
    bm.free()


def lip_weights(obj, mask):
    """Feather jaw motion across connected cheek loops, never across the gap."""
    mesh = obj.data
    weights = np.zeros((len(mesh.vertices),len(obj.vertex_groups)))
    for vertex in mesh.vertices:
        for group in vertex.groups:
            weights[vertex.index,group.group] = group.weight
    edges = np.empty((len(mesh.edges),2),np.int32)
    mesh.edges.foreach_get('vertices',edges.ravel())
    a,b = edges.T
    i,j = np.r_[a,b],np.r_[b,a]
    active = mask[i] > .002
    i,j = i[active],j[active]
    indices, dst, counts = np.unique(i,return_inverse=True,return_counts=True)
    for _ in range(7):
        average = np.zeros((len(indices),weights.shape[1]))
        np.add.at(average,dst,weights[j])
        weights[indices] += .64*mask[indices,None]*(average/counts[:,None]-weights[indices])
    for idx in indices:
        w = weights[idx]
        keep = w.argsort()[-4:]
        keep = keep[w[keep] > .0001]
        for group_id in [g.group for g in mesh.vertices[idx].groups]:
            if group_id not in keep:
                obj.vertex_groups[group_id].remove([int(idx)])
        total = sum(w[keep])
        for g in keep:
            obj.vertex_groups[g].add([int(idx)],float(w[g]/total),'REPLACE')


def refine(obj):
    mesh = obj.data
    skin = obj.name == 'Features'
    co = np.empty((len(mesh.vertices),3), np.float32)
    mesh.vertices.foreach_get('co',co.ravel())
    p = co.astype(float)*1000
    p[:,2] -= 1600
    x,d,h = p.T.copy()
    a = abs(x)
    front = ramp(d,86,110)
    def pad(cx,cy,w,r):
        return np.exp(-((a-cx)/w)**2-((h-cy)/r)**2)
    # Keep the lower lashes on the mobile margin, curving over the globe.
    p[:,0] += front*np.sign(x)*(2.28*pad(18,-2,5,6)-.5*pad(45,0,4,5))
    p[:,2] += front*(.61*pad(22,-4,5,3)+.04*pad(34,-5,6,3)
                      +.58*pad(41,-3,5,3)-1.18*pad(23,4,5,3)+.27*pad(39,4,7,4)-.48*pad(32,6,7,3))
    p[:,1] += front*(.79*pad(23,-4,6,4)+.96*pad(44,1,6,7))
    if skin:
        # The palpebral fold sweeps up towards the temple. Two different
        # radii give the thin lid and the soft orbital fat beneath it.
        u = a-32
        f = h+10.2-.026*u*u-.094*u
        orbit = ramp(a,14,24)*ramp(52-a,0,12)*ramp(d,108,117)
        p[:,1] += orbit*(.72*np.exp(-((f-1.9)/2.4)**2)
                        -.41*np.exp(-((f+.9)/1.43)**2)
                        +.57*np.exp(-((f+4.3)/3.35)**2)
                        -.26*np.exp(-((f+8.5)/2.2)**2))
        p[:,1] += front*(.8*pad(28,7,11,3)-.93*pad(31,10,11,2.6))
        # Shape the bulb, columella and two alar rims in transverse slices.
        # Avoid applying the projection to the lining behind the aperture.
        zone = ramp(d,121,132)*ramp(20-a,0,6)*ramp(-h,24,34)*ramp(h,-51,-45)
        fair(mesh,p,.17*zone)
        goal = patch([
            [145,144,142,139,135,132,130,127,125,123],
            [148,147,145,142,138,135,134,132,128,124],
            [150,149,147,144,139,137,137,135,131,126],
            [151,150,148,145,140,138,139,138,133,127],
            [151,150,148,145,141,140,141,140,135,128],
            [149,148,146,143,141,141,142,141,136,128],
            [147,146,144,139,136,137,140,139,133,126],
            [144,142,138,134,132,133,136,134,127,124],
            [139,137,133,131,130,128,126,124,123,122]
        ],abs(x-.25)/2,(-h-30)/2)
        p[:,1] += .62*zone*np.clip(goal-p[:,1],-6,4)
        p[:,2] += zone*(.34*pad(1,-37,5,5)-.67*pad(8,-40,3,3))
        # Cup the underside just behind the rim. The columella remains
        # lower and forward of the two recessed nostrils.
        cavity = np.exp(-((p[:,1]-138.)/3.2)**2-((a-8.6)/3.85)**2)
        p[:,2] += 2.28*cavity*ramp(-h,39,43)
        p[:,2] -= zone*(1.12*pad(4,-43,3,3)+.72*pad(12,-42,3,3))
        p[:,1] += zone*(.98*pad(4,-42,4,4)+.83*pad(12,-37,3,4))
        fair(mesh,p,.16*zone)
        # Ease the rim where the alar wall folds into the upper lip.
        fair(mesh,p,.39*ramp(d,119,135)*pad(9,-40,7,4))
        # Pin the central lip opening and draw the commissures together.
        seam = h+66.65
        p[:,2] -= front*seam*.66*pad(16,-66.65,7,3.7)
        p[:,2] += front*(.55*pad(5,-65,6,2)-.53*pad(1,-69,5,2.4)
                         -.79*pad(6,-75,8,3)+.16*pad(18,-66,6,6))
        p[:,1] += front*(1.15*pad(10,-73,6,4)-.52*pad(16,-68,4,4)
                         +.84*pad(5,-61,5,4)-.68*pad(0,-59,3,3))
        p[:,2] -= .27*front*pad(15,-67,6,3)
        p[:,1] += .78*front*pad(9,-72,6,4)
        # In the donor atlas the lower lip doubles back above the
        # aperture. Its inner vertices need the same motion as its edge.
        inner = np.zeros(len(mesh.vertices))
        for loop in mesh.loops:
            i = loop.vertex_index
            if a[i] < 21 and -80<h[i]<-57 and d[i]>111:
                u,v = mesh.uv_layers[0].data[loop.index].uv
                if .16<u<.26 and .872<1-v<.881:
                    inner[i] = max(inner[i],(1-v-.872)/.0025)
        # The return fold shares the external lip chart. Assign its
        # inward-facing quads to the cavity swatch, leaving UV2 intact.
        chart = mesh.uv_layers[0].data
        for face in mesh.polygons:
            i = mesh.loops[face.loop_start].vertex_index
            if a[i]>22 or not -79<h[i]<-56 or d[i]<105:
                continue
            uv = [chart[j].uv for j in face.loop_indices]
            v = 1.-sum(pt.y for pt in uv)/len(uv)
            if .876<v<.883 and .169<uv[0].x<.252 and max(a[j] for j in face.vertices) < 16:
                for pt in uv:
                    pt.x = .035 + (pt.x-.21)*.39
        opening = ramp(17-a,0,6)
        inside = np.minimum(1.,inner)*opening
        p[:,2] -= inside*np.maximum(0.,p[:,2]+67.42-.009*x*x)
        p[:,1] -= inside*ramp(inner,1.18,1.9)*8.16
        p[:,1] += front*(.85*pad(5,-61,5,3)+.59*pad(7,-73,8,3))
        p[:,2] -= front*1.27*pad(20,-99,11,9)
        # Follow the mandible from below the ear to the chin. Draw in
        # only the band below the ridge, preserving the throat in front.
        angle = h + 62 + .42*(d-23)
        band = ramp(d,1,25)*ramp(113-d,0,31)*ramp(a,16,39)
        p[:,0] += np.sign(x)*band*(2.61*np.exp(-((angle-1.5)/7.3)**2)
                                    -6.74*np.exp(-((angle+14)/13.5)**2))
        p[:,2] += band*(3.2*np.exp(-((angle+10)/11)**2)-1.59*np.exp(-((angle-5)/9)**2))
        fair(mesh,p,.32*band*ramp(-h,43,60)*ramp(h,-125,-103))
        # Restore width where the frontal cheek outline crosses the
        # jaw. The far cheek in the turned view is further forward.
        lateral = ramp(d,5,29)*ramp(96-d,0,25)
        p[:,0] += np.sign(x)*lateral*(3.09*pad(44,-83,15,13)-1.26*pad(60,-52,11,14))
        # Match the profile at the root, tip and vermilion without
        # carrying the changes back into the cavity.
        p[:,1] += front*(1.34*pad(5,13,10,7)+.47*pad(1,-15,7,5)
                          +.86*pad(1,-39,5,5)+.68*pad(0,-47,4,5))
        p[:,1] -= ramp(d,128,132)*(1.41*pad(4,-56,9,6)+.89*pad(3,-73,8,6))
        p[:,1] += front*(1.27*pad(1,-52,5,2.8)-.43*pad(1,-38,5,3)
                        +.94*pad(0,-45,5,2)-.64*pad(2,19,9,6)+.64*pad(1,10,6,5))
        p[:,1] += ramp(d,127,132)*(1.74*pad(3,-64,7,2.35)-1.13*pad(3,-58,7,3))
        p[:,1] -= ramp(d,129,131)*.75*pad(1,-68,6,1.6)
        p[:,1] -= .48*pad(45,-12,12,6)*front
        p[:,2] -= .76*ramp(d,129,134)*pad(4,-65,6,2.35)
        p[:,2] -= .65*ramp(d,126,130)*pad(2,-68,5,2.2)
        p[:,0] += np.sign(x)*front*(.46*pad(44,-35,8,14)-.53*pad(28,-83,8,8))
    p[:,2] += 1600
    mesh.vertices.foreach_set('co',np.asarray(p*.001,dtype=np.float32).ravel())
    if skin:
        lip_weights(obj,front*ramp(a,8,16)*ramp(29-a,0,9)*ramp(20-abs(h+69),0,9))
        jaw = obj.vertex_groups['Jaw']
        for i in np.flatnonzero(inside>.01):
            for g in mesh.vertices[i].groups:
                if g.group!=jaw.index:
                    g.weight *= 1.-inside[i]
            weight = sum(g.weight for g in mesh.vertices[i].groups if g.group==jaw.index)
            jaw.add([int(i)],weight+(1-weight)*inside[i],'REPLACE')
        # Occlusion where the jaw overhangs the neck. Bake it into the
        # rest mesh so the edge tracks the moving mandible in shadow.
        crease = ramp(d,1,32)*ramp(122-d,0,27)*ramp(a,9,33)
        tint = 1-.33*crease*np.exp(-((angle+11)/10)**2)
        colors = mesh.color_attributes['Dye'].data
        for loop in mesh.loops:
            factor = tint[loop.vertex_index]
            if factor < .996:
                r,g,b,alpha = colors[loop.index].color
                colors[loop.index].color = (r*factor,g*factor,b*factor,alpha)
    else:
        dentition(obj)
    mesh.update()
