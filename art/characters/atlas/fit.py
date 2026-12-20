"""Fit a new head in one solve on the CC0 female source. Coordinates in mm.
Each line pairs a point on the registered cage with a design-space constraint.
X is reflected for paired features. D is depth toward the front. H is eye height.
"""
import numpy as np

# Source -> target. Locks at the back of the skull keep neck and ear proportions.
CONTROL = [
    (0,94,80, 0,105,88), (0,121,50, 0,132,55),
    (0,126,30, 0,136,33), (0,127,16, 0,138.4,16),
    (0,126,6, 0,135,6), (0,128,1, 0,133,-4),
    (0,138,-10, 0,138.2,-17), (0,146,-18, 0,142,-26),
    (0,152,-29, 0,149,-36.62), (0,149,-34, 0,148,-42.2),
    (0,139,-42, 0,138.4,-47.65), (0,138,-46, 0,133.7,-52),
    (0,142,-55, 0,136.6,-61.6), (0,136,-62, 0,129.1,-68.92),
    (0,139,-69, 0,131.75,-75.35), (0,130,-79, 0,126.5,-81),
    (6,136,-63, 5.5,127.8,-69.45),
    (0,129,-89, 0,125.6,-92), (0,122,-101, 0,121.2,-104.15),
    (0,101,-107, 0,101,-108.4), (0,75,-120, 0,70,-119),
    (0,70,-159, 0,70,-159), (0,-37,10, 0,-40,10),
    (0,30,97, 0,34,108), (0,15,-90, 0,15,-90),
    (58,42,47, 61,42,51), (50,97,52, 53,100,56),
    (41,117,19, 43,121,19), (24,122,15, 25,126,15),
    (15,124,12, 15,127,11),
    (20.6,114,-2, 16.1,113.6,-5.4), (25,117,3, 23,115.5,2.51),
    (32,118,5, 32,119.39,5.64), (39,115,3, 41,115,4.52),
    (43.5,109,0, 48.15,107.8,1.44), (39,115,-4, 41,114.35,-3.87),
    (32,118,-5, 32,118.97,-6.42), (25,117,-4, 23,115.6,-5.03),
    (32,105,0, 32.05,105.75,.04), (28,119,-12, 28,121.36,-13),
    (32,118,-8, 32,120.12,-9.53), (32,119,-10, 32,119.6,-11.3),
    (23,118,-8, 22,118.75,-9.25), (41,114,-7, 43,115.83,-6.9),
    (38,115,-9, 39,115.91,-10.5),
    (33,118,8, 33,118.9,8.1), (30,119,11, 30,121.4,11.4),
    (14,120,-13, 14,123,-16), (47,114,-16, 48.1,114.5,-17),
    (62,91,-21, 62,91,-21), (70,62,-23, 69,62,-25),
    (5,150,-29, 5.0,147.5,-36.8),
    (11,136,-28, 11.2,139.4,-36), (15,134,-34, 15.6,135,-40),
    (9,141,-36, 8,139,-42), (17,127,-40, 16,126,-46),
    (26,125,-30, 26,124,-34), (45,113,-32, 44.2,112.3,-33),
    (59,92,-44, 56,92,-44), (45,107,-51, 41.2,106,-51),
    (24,125,-63, 22.3,119,-67.55), (11,137,-56, 10,132.7,-60),
    (12,136,-69, 11.7,129,-74), (28,116,-80, 26.2,112,-81),
    (17,122,-95, 16,121,-97), (34,98,-86, 31.7,96,-87.4),
    (52,66,-75, 49.95,65,-74), (61,46,-51, 55.65,44,-52),
    (66,42,-30, 66,40,-30), (73,32,-17, 73,31,-17),
    (60,65,-61, 57.1,64,-61), (49,78,-79, 47.4,77,-79),
    (39,112,-68, 35.8,109.2,-68), (32,107,-86, 28.6,104,-86),
    (4,139,-60, 4,135.6,-65.72), (7,140,-55, 6,136,-59.6),
    (3,138,-64, 3,127.65,-70.1), (9,137,-67, 8.6,129.9,-74.3),
    (0,139,-72, 0,131.9,-79.4), (0,137,-63, 0,128.65,-69.45),
    (0,139,-60, 0,135.15,-65.95),
    (52,24,-82, 44.7,23,-82), (51,22,-99, 43.9,22,-99),
    (51,-6,-116, 44,-6,-116), (59,43,-66, 55,42,-66),
    (35,65,-93, 34,62,-93), (25,85,-98, 23.1,86,-100),
    (44,58,-115, 41,55,-115), (50,27,-140, 47,27,-140),
    (64,0,17, 64,0,17), (45,-34,10, 45,-34,10)
]
def kernel(a,b):
    return np.sqrt(1.65**2+np.maximum(0.,(a*a).sum(1)[:,None]+(b*b).sum(1)-2*a@b.T))
def spline(p,controls):
    k=np.array([row for row in controls]+[(-x,d,h,-a,b,c) for x,d,h,a,b,c in controls if x])
    src=k[:,:3]
    affine=np.column_stack([np.ones(len(src)),src])
    block=np.block([[kernel(src,src)-np.eye(len(src))*.36,affine],[affine.T,np.zeros((4,4))]])
    coeff=np.linalg.solve(block,np.vstack([k[:,3:]-src,np.zeros((4,3))]))
    q=np.empty_like(p)
    for part in np.array_split(np.arange(len(p)),16):
        q[part]=p[part]+kernel(p[part],src)@coeff[:-4]+coeff[-4]+p[part]@coeff[-3:]
    return q

def oral_seam(mesh,p):
    # Diffuse orientation on the connected mucosal surfaces. Opposing lips
    # touch in the source, so distance in world space cannot separate them.
    x,d,h=p.T
    nd=np.empty_like(p,dtype=np.float32)
    mesh.vertices.foreach_get('normal',nd.ravel())
    nd[:,:2]*=-1
    subset=(abs(x)<26)&(d>113)&(abs(h+62)<15)
    edges=np.empty((len(mesh.edges),2),np.int32)
    mesh.edges.foreach_get('vertices',edges.ravel())
    a,b=edges[subset[edges].all(1)].T
    a,b=np.r_[a,b],np.r_[b,a]
    ix,inv,count=np.unique(a,return_inverse=True,return_counts=True)
    f=np.clip((-62-h)/4,-1,1)
    wet=(abs(h+62)<3)&(nd[:,1]<.72)&(abs(nd[:,2])>.6)
    f[wet]=np.sign(nd[wet,2])
    for _ in range(16):
        f[ix]=np.bincount(inv,weights=f[b])/count
        f[wet]=np.sign(nd[wet,2])
    # Smooth the interior return along the surface while preserving the split.
    for _ in range(3):
        f[ix]=.4*f[ix]+.6*np.bincount(inv,weights=f[b])/count
    return f*np.exp(-((h+62)/6)**2-(x/15)**4)*np.clip((d-114)/10,0,1)

def reconstruct(p,spheres,mesh):
    basis=np.vstack((p,spheres))*[.956,1,.915]-[0,15.5,0]
    solved=spline(basis,CONTROL)
    q=solved[:-2]
    # Match the lip contact arc separately for the upper and lower loops.
    seam=oral_seam(mesh,basis[:-2])
    lower=np.maximum(seam,0.)
    x,d,h=basis[:-2].T
    q[:,2]-=1.38*seam
    q[:,2]+=(.32*abs(seam)+.44*lower)*np.exp(-(x/7.4)**2)
    q[:,1]-=lower*(1.58*np.exp(-((abs(x)-10.4)/4.75)**2)+.23)*np.exp(-((h+61.7)/1.27)**2)
    # The profile knots are sampled on the outer vermilion only. Keep
    # the lining out of the fit. Ease into the groove beneath the lip.
    profile=np.array([[-84,125.3],[-82,125.5],[-81,126.6],[-80,129.9],
                      [-79,131.55],[-78,131.7],[-77,132.4],[-75,132.5],
                      [-73,132.15],[-72,131.7],[-71,130.8],[-70,129.8],
                      [-69,128.4],[-68,127.5],[-67,131.8],[-66,134.9],
                      [-65,135.6],[-64,136.1],[-62,136.7],[-60,136.8],
                      [-58,135.95],[-56,134.7]])
    z=q[:,2]
    goal=np.interp(z,*profile.T)
    # Only fit the outer edge. Do not collapse the return fold.
    outside=np.clip((d-132)/5,0.,1.)*np.clip((z+84)/3,0.,1.)*np.clip((-56-z)/3,0.,1.)
    q[:,1]+=.72*outside*np.exp(-(x/7.4)**4)*np.clip(goal-q[:,1]-.017*x*x,-1.7,2.1)

    # The source multires contains folded faces behind each socket,
    # on one ear and within the mouth. Relax only these connected zones.
    # The lower cushion rolls gradually underneath the lip in profile.
    clear_folds(mesh,q,(82,6,16,3))
    # The side camera puts the helix near row 280 and the lobe near
    # row 414. Carry the concha as a unit and blend into the temporal scalp.
    def gate(v):
        v=np.clip(v,0.,1.)
        return v*v*(3.-2.*v)
    pinna=gate((abs(x)-53)/16)*gate((69-d)/25)*gate((d+17)/25)*gate((h+70)/24)*gate((48-h)/41)
    q[:,2]+=pinna*(3.65+6.1*gate((h+46)/45))
    q[:,1]+=pinna*(.16*(30-d)-.9)
    q[:,0]-=pinna*np.sign(x)*gate((abs(x)-69)/15)*1.7
    # Keep the nostril openings and wings together as the nasal base narrows.
    # Taper the width change to zero at the bridge and the nasolabial fold.
    q[:,0]*=1.-.078*np.exp(-((q[:,2]+40)/11)**2-(q[:,0]/21)**4)*gate((q[:,1]-112)/18)
    # Align the oral slit to the measured upper and lower contact arcs.
    # Move the entire corner as one unit. Between the central incisors
    # the two mucosal returns need independent room to roll inwards.
    lateral=np.abs(q[:,0])
    anchors=[0,3,6,9,12,15,18,21,24]
    shift_top=np.interp(lateral,anchors,[.64,.33,.14,.06,-.41,-1.05,-1.04,-.56,0])
    shift_bottom=np.interp(lateral,anchors,[-.21,-.62,-.68,-.72,-.84,-1.02,-1.04,-.56,0])
    ramp=gate((-65.95-q[:,2])/2.95)
    band=np.exp(-((q[:,2]+67.45)/5.85)**2)*gate((q[:,1]-110)/13)
    q[:,2]+=band*((1-ramp)*shift_top+ramp*shift_bottom)
    # Relax the sharp undercut along connected skin loops only.
    clear_folds(mesh,q,(0,0,0,6))
    z=q[:,2].copy()
    pad=np.exp(-(lateral/12.5)**4)*gate((q[:,1]-116)/11)
    q[:,1]+=pad*(.49*np.exp(-((z+73.5)/4.3)**2)+.19*np.exp(-((z+62.17)/3.6)**2))
    # Centre each globe in the orbit. Ease the inner membrane onto a
    # spherical contact surface without stretching the visible aperture.
    centres=solved[-2:].copy()
    centres[:,1]=105.35
    for centre in centres:
        u,v,w=(q-centre).T
        r2=u*u+w*w
        shell=np.sqrt(np.maximum(0.,12.26**2-r2))
        # A hard clamp flattens the two returning surfaces into each other.
        lift=.47*np.logaddexp(0.,(shell-v)/.47)*gate((12.4**2-r2)/12.)
        q[:,1]+=lift*gate((v+1.)/3.)
    return q,centres



def conjunctiva(index,centre):
    """Join the 12.1 mm round moving globe to the stationary corners.
    The inner lip of the annulus begins embedded in sclera outside the iris.
    Its outer border rolls inside the orbit, hidden behind the facial skin.
    """
    import bpy
    from math import sin,cos,tau,exp,sqrt
    side=1 if index==0 else -1
    vs=[]; faces=[]
    n=80
    for j in range(25):
        radius=7.2+j*.46
        for i in range(n):
            a=tau*i/n
            u=radius*cos(a)
            h=radius*sin(a)
            # Blend the scleral tangent into the deeper temporal commissure.
            nasal=(1-cos(a))*.5
            slope=.63-.435*nasal
            drop=(radius-8.)
            depth=8.86-slope*drop-(.047-.039*nasal)*drop**2
            depth-=.058*h*h
            # Contact is tangent on the inside and dips into the socket
            # at the far margins rather than intersecting the lid.
            blend=max(0.,min(1.,(radius-7.6)/3.7))
            inner=sqrt(max(0.,12.1**2-radius**2))-.004
            depth=inner+(depth-inner)*blend*blend*(3.-2.*blend)
            depth+=.62*exp(-((u+12.7)/1.45)**2-((h+3.3)/1.83)**2)
            vs.append(((centre[0]+side*u)*.001,(centre[1]+depth)*.001,1.6+(centre[2]+h)*.001))
            if j:
                k=j*n+i
                m=j*n+(i+1)%n
                f=(k-n,m-n,m,k)
                faces.append(f if side>0 else f[::-1])
    mesh=bpy.data.meshes.new('Conjunctiva')
    mesh.from_pydata(vs,[],faces)
    mesh.update()
    for face in mesh.polygons:face.use_smooth=True
    ob=bpy.data.objects.new('Canthal rim',mesh)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def clear_folds(mesh,q,amounts):
    edges=np.empty((len(mesh.edges),2),np.int32)
    mesh.edges.foreach_get('vertices',edges.ravel())
    x,d,h=q.T.copy()
    def zone(centre,axes):
        r=np.linalg.norm((np.column_stack([abs(x),d,h])-centre)/axes,axis=1)
        return np.clip(2.1-1.6*r,0.,1.)
    masks=[zone((27,92,0),(9,4,9)),zone((68,35,-24),(3,5,7))*(x<0),zone((18,120,-67.4),(5,5,3.7)),
           zone((5,131,-78.7),(11,6,3.8))]
    for mask,iters in zip(masks,amounts):
        if iters==0:continue
        i,j=edges.T
        i,j=np.r_[i,j],np.r_[j,i]
        ok=mask[i]>0
        u,idx,count=np.unique(i[ok],return_inverse=True,return_counts=True)
        for _ in range(iters):
            mean=np.column_stack([np.bincount(idx,weights=v[j[ok]]) for v in q.T])/count[:,None]
            q[u]+=.65*mask[u,None]*(mean-q[u])
