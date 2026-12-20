"""Finch, final surface pass in Blender. Units are mm from the eye plane.

Work on the evaluated subdivision so the nose sections and lower orbital
rim have enough samples. Preserve the skinning cage, UVs and all seams.
"""
import numpy as np


def ramp(x, low, high):
    u = np.clip((x-low)/(high-low), 0., 1.)
    return u*u*(3.-2.*u)


def fair(mesh, p, mask):
    """Relax transitions on connected loops only. Pin the moving margins."""
    edges = np.empty((len(mesh.edges), 2), np.int32)
    mesh.edges.foreach_get('vertices', edges.ravel())
    i, j = edges.T
    i, j = np.r_[i,j], np.r_[j,i]
    eligible = mask[i] > .001
    i, j = i[eligible], j[eligible]
    idx, i, count = np.unique(i, return_inverse=True, return_counts=True)
    rest = p[idx].copy()
    for _ in range(15):
        mean = np.column_stack([np.bincount(i, weights=q[j]) for q in p.T])/count[:,None]
        delta = p[idx] + .54*mask[idx,None]*(mean-p[idx]) - rest
        # Limit shrinkage at the jaw angle.
        p[idx] = rest + delta/np.maximum(1., np.linalg.norm(delta,axis=1)/3.4)[:,None]


def sections(u, knots, rows):
    """Cubic sections with tangent limited at changes in slope."""
    k = np.asarray(knots, float)
    q = np.asarray(rows, float)
    slopes = np.diff(q, axis=0)/np.diff(k)[:,None]
    a,b = slopes[:-1], slopes[1:]
    m = np.zeros_like(q)
    np.divide(2*a*b, a+b, out=m[1:-1], where=a*b>0.)
    i = np.clip(np.searchsorted(k, u)-1, 0, len(k)-2)
    w = (k[i+1]-k[i])[:,None]
    t = np.clip((u-k[i])[:,None]/w, 0., 1.)
    return q[i]+(q[i+1]-q[i])*t*t*(3.-2.*t)+w*t*(1.-t)*((1.-t)*m[i]-t*m[i+1])


def nose(p):
    # From nasion through tip to the rolled rim. Keep the inward facing
    # lining and the slit at the base of the alae free of the projection.
    x,d,h = p.T.copy()
    a = abs(x-.35)
    region = (a<23)&(h<11)&(h>-46)&(d>112)
    a,d,h = a[region],d[region],h[region]
    stations = [0,3,6,9,12,15,17,20,23]
    rows = sections(-h, [-11,0,10,20,25,30,33,36,38,40,42,45], [
        [136,135,134,132,129,125,123,122,121],
        [135,134,132,129,125,122,121,120,119],
        [137,136,134,130,126,123,121,120,119],
        [142,141,138,133,129,126,124,122,121],
        [145,144,140,134,130,128,125,122,121],
        [148,147,143,137,133,131,126,121,120],
        [150,149,146,140,138,136,128,120,120],
        [150,149,146,141,142,139,130,120,120],
        [149,148,145,140,142,140,130,120,120],
        [148,147,144,139,140,138,128,120,120],
        [145,144,141,136,137,134,126,120,120],
        [138,137,134,132,130,128,124,121,121]])
    # Interpolate each sample across its own transverse section.
    # Symmetric centre tangent.
    k = np.array(stations)
    i = np.clip(np.searchsorted(k,a)-1,0,len(k)-2)
    w = k[i+1]-k[i]
    t = (a-k[i])/w
    dy = np.zeros_like(rows)
    dy[:,1:-1] = (rows[:,2:]-rows[:,:-2])/(k[2:]-k[:-2])
    j = np.arange(len(i))
    goal = rows[j,i]+(rows[j,i+1]-rows[j,i])*t*t*(3.-2.*t)
    goal += w*t*(1.-t)*((1.-t)*dy[j,i]-t*dy[j,i+1])
    rim = ramp(d,129,139)*ramp(a,3,7)*ramp(17-a,0,3)
    mask = ramp(23-a,0,5)*ramp(11-h,0,12)*ramp(h+46,0,4)
    mask *= 1.-ramp(-h,36,40)*ramp(a,3,7)*ramp(18-a,0,3)*(1.-rim)
    p[region,1] += .91*mask*np.clip(goal-d,-5.,5.)


def finish(mesh, skin):
    co = np.empty((len(mesh.vertices),3), np.float32)
    mesh.vertices.foreach_get('co',co.ravel())
    p = co.astype(float)*1000.
    p[:,2] -= 1600.
    x,d,h = p.T.copy()
    a = abs(x)
    if skin:
        movable = ramp(d,19,65)*ramp(h,-134,-111)*ramp(55-h,0,22)*ramp(69-a,0,10)
        movable *= 1.-ramp(a,8,15)*ramp(56-a,0,7)*ramp(13-abs(h),0,6)
        movable *= 1.-ramp(26-a,0,8)*ramp(11-abs(h+66),0,7)
        movable *= 1.-ramp(20-a,0,6)*ramp(8-abs(h+41),0,5)
        fair(mesh,p,movable)
    x,d,h = p.T.copy()
    a = abs(x)
    def pad(cx,cy,w,r):
        return np.exp(-((a-cx)/w)**2-((h-cy)/r)**2)
    front = ramp(d,57,103)
    # Extend the masseter into the mandibular body and restore the
    # soft tissue between the chin and cheek. Avoid moving the neck.
    side = ramp(d,14,61)*ramp(h,-128,-103)*ramp(72-a,0,12)
    wide = 4.05*pad(48,-71,21,30)+3.2*pad(28,-86,18,21)+1.6*pad(53,-40,13,19)
    p[:,0] += side*np.tanh(x/14)*wide + 1.1*ramp(d,27,60)*pad(44,-82,16,18)
    p[:,2] -= side*(2.85*pad(30,-92,19,16)+1.18*pad(11,-102,14,10))
    p[:,1] += front*(1.8*pad(39,-56,18,24)+1.6*pad(26,-80,17,17)
                     +1.5*pad(10,-93,14,16)+2.4*pad(0,-96,13,9))
    # Shallow the brow boss, soften the tear trough and extend the
    # zygomatic plane medially to support the lower lid.
    p[:,1] += front*(-2.1*pad(25,20,27,12)+.7*pad(34,-15,16,8)
                     -.45*pad(31,-9,13,4)+.3*pad(47,-18,12,14)
                     -3.8*pad(25,-33,12,19)-1.1*pad(37,-26,9,13))
    p[:,2] += front*(+.05*pad(17,16,9,8)-.52*pad(40,21,12,10)
                     +.65*pad(30,5,9,3)-.51*pad(16,-3,5,4)-.75*pad(40,4,5,4)
                     +.22*pad(25,-5,9,4)-.39*pad(21,3,4,3)-.12*pad(46,1,5,4))
    p[:,0] += front*np.sign(x)*(-1.25*pad(19,1,6,6)-.92*pad(47,1,5,4))
    p[:,1] += front*(1.*pad(28,7,11,3)-.72*pad(34,10,12,2.8)
                     -.44*pad(36,-8,13,3.7)+.18*pad(36,-14,13,5.)
                     +3.93*pad(6,17,15,10)+.83*pad(32,15,19,6))
    # Carry the superciliary arch laterally over the near orbital rim.
    # Keep the brow roots with the skin and pin both lash lines.
    arch = front*ramp(h,8,15)*pad(36,19,15,10)
    p[:,0] += np.sign(x)*4.45*arch
    p[:,2] += 1.03*arch
    p[:,1] -= 1.24*arch
    # Tuck the corners, roll the vermilion towards the wet line and
    # restore the gentle convexity above the labiomental groove.
    p[:,1] += front*(2.34*pad(4,-59,9,4)-1.25*pad(0,-64,10,2.8)+.7*pad(8,-55,12,5)
                     -.88*pad(19,-66,6,6)-.95*pad(5,-70,11,5)
                     -1.2*pad(7,-81,17,4)+1.31*pad(0,-75,14,3.5))
    p[:,2] += front*(-1.22*pad(0,-59,2.8,3)+.62*pad(5,-59,3,3)
                     -1.88*pad(6,-74,10,4)+.31*pad(20,-65,7,5)
                     +.19*pad(6,-65,5,2.6)-.19*pad(0,-64,3.6,3)
                     -.22*pad(14,-65,5,3)+.54*pad(12,-71,6,3.2)
                     +.78*pad(17,-66,14,13)+.67*pad(0,-76,12,7))
    p[:,0] -= front*np.tanh(x/10)*1.65*pad(22,-65,11,10)
    if not skin:
        # Seat the fine lash roots inside the lid, especially in profile.
        p[:,1] -= front*.74*pad(31,-4,15,3.4)
    if skin:
        nose(p)
        # Build out the base of each wing along its lateral face. In
        # sagittal section this arc turns back under the nostril sill.
        x,d,h = p.T.copy()
        a = abs(x-.35)
        bulb = np.exp(-((d-131.)/7.5)**2 - ((h+37.)/6.8)**2)
        p[:,0] += np.sign(x)*ramp(a,10,15)*ramp(22-a,0,5)*bulb*1.1
        p[:,1] += front*(-1.3*pad(12,-33,5,6)-1.55*pad(9,-37,4,3)
                         +1.6*pad(13,-41,4,3)-.9*pad(0,-30,7,5)
                         +1.3*pad(0,-43,5,3))
        p[:,2] += front*(-1.5*pad(14,-39,5,5)+.65*pad(7,-40,3,3))
        # Fair the wing, chin and cheek after moving the underlying planes.
        x,d,h = p.T.copy()
        a = abs(x)
        alar = ramp(d,110,124)*ramp(25-a,0,7)*ramp(13-abs(h+34),0,6)
        lip = ramp(d,112,128)*ramp(29-a,0,8)*ramp(15-abs(h+66),0,6)
        chin = ramp(d,32,79)*ramp(-h,76,95)*ramp(h,-124,-103)
        fair(mesh,p,np.maximum.reduce([.28*alar,.06*lip,.71*chin]))
        # Profile landmarks from the quay plate. Draw the root back,
        # carry the columella down, and bring the tip ahead of the wings.
        x,d,h = p.T.copy()
        a = abs(x-.35)
        p[:,1] += front*(-2.25*pad(0,-6,10,13)-.8*pad(0,-19,10,8)
                         +.42*pad(0,-38,7,7)-1.1*pad(0,-28,8,6)+2.35*pad(1,-47,7,5))
        p[:,2] -= front*1.4*pad(0,-42,6,5.4)
        # Roll the lateral wall around an elliptical section in the
        # sagittal plane and tuck it into the cheek at the far edge.
        r = np.sqrt(((d-133.)/8.7)**2+((h+37.)/7.6)**2)
        flank = ramp(a,10,15)*ramp(23-a,0,5)*ramp(1.4-r,0,.5)
        p[:,0] += np.sign(x)*flank*(1.7-3.2*r*r)
        p[:,2] -= front*1.45*pad(14,-41,4,4)
        p[:,1] += front*(3.05*pad(8,-40,4,4)-.35*pad(14,-37,4,5))
        # Lift just the aperture, keeping a round lower sill.
        p[:,2] += front*(.45*pad(8,-40,4,3)-.73*pad(6,-37,5,3))
        # Round the lateral tip cartilage into the columella. This
        # controls the oblique outline independently of the bridge.
        tip = ramp(d,134,145)*pad(6,-37,5.4,6.2)
        p[:,0] -= np.tanh(x/4)*1.16*tip
        p[:,2] += 1.63*tip + front*.88*pad(8,-42,6,4)
        p[:,1] += front*(.48*pad(1,-33,7,4)-.48*pad(3,-39,4,3))
        fair(mesh,p,.12*alar)
    contour(mesh, p, skin)
    p[:,2] += 1600.
    mesh.vertices.foreach_set('co',np.asarray(p*.001,dtype=np.float32).ravel())
    mesh.update()


def patch(net, u, v):
    """Bicubic B-spline surface. Coordinates are in control intervals."""
    def weights(t):
        k = np.floor(t).astype(int)
        t = t-k
        return k, np.stack(((1-t)**3, 4-6*t*t+3*t**3,
                            1+3*t+3*t*t-3*t**3, t**3), axis=1)/6
    j, a = weights(u)
    i, b = weights(v)
    k = np.arange(-1,3)
    grid = np.asarray(net)
    cols = np.clip(j[:,None]+k, 0, grid.shape[1]-1)
    rows = np.clip(i[:,None]+k, 0, grid.shape[0]-1)
    return np.einsum('ki,kij,kj->k',b,grid[rows[:,:,None],cols[:,None,:]],a)


def contour(mesh, p, skin):
    """Sculpt the upper cheek, buccal plane and mandibular border together."""
    x,d,h = p.T.copy()
    a = abs(x)
    front = ramp(d,67,108)
    def pad(cx,cy,w,r):
        return np.exp(-((a-cx)/w)**2-((h-cy)/r)**2)
    if skin:
        # Depth control net. The cheek crest rises towards the temple, then
        # turns under the cheekbone and meets the soft pad beside the mouth.
        # Columns 10..65 mm from midline in 5 mm steps. Rows 0..-90 by 10.
        depth = patch([
            [129,124,120,118,118,117,116,113,109,105, 99,84],
            [131,124,120,120,120,120,119,117,113,108,100,85],
            [134,126,122,123,124,124,123,121,117,111,101,86],
            [139,131,123,124,125,125,124,121,116,110, 99,82],
            [138,131,124,124,124,123,122,118,113,107, 95,73],
            [132,129,126,124,123,122,119,115,110,102, 91,67],
            [135,131,127,124,122,119,115,111,105, 97, 80,60],
            [131,128,124,122,120,117,113,108,101, 87, 69,54],
            [126,124,123,122,118,114,109,101, 89, 67, 51,40],
            [125,123,120,117,112,105, 95, 83, 65, 51, 40,32],
        ], (a-10)/5, -h/10)
        # Pin the lower lid, nose wings, wet line, ear and oral cavity.
        inside = 14+7*ramp(-h,36,61)
        mix = ramp(a-inside,0,9)*ramp(61-a,0,10)*ramp(-h,6,16)*ramp(h,-91,-71)
        mix *= ramp(d,76,100)*ramp(d-depth,-13,-5)
        p[:,1] += mix*np.clip(depth-d,-5.5,7.)
        # Give the medial cheek a separate transition into the nasolabial fold.
        p[:,1] -= front*1.05*pad(19,-47,6,9)
        p[:,1] += front*(1.05*pad(24,-42,7,12)+.55*pad(24,-53,7,10))
        # Roll the jaw in under the ear. The mental pad rounds out earlier.
        side = ramp(d,12,46)*ramp(113+h,0,19)*ramp(73-a,0,12)
        p[:,0] += side*np.sign(x)*(-1.5*pad(62,-41,12,21)
                    +.23*pad(52,-67,13,18)+1.62*pad(30,-90,17,14))
        p[:,2] -= side*(1.24*pad(28,-91,15,13)+.22*pad(16,-101,11,10))
        p[:,1] += front*(2.08*pad(17,-89,11,10)-.7*pad(27,-75,11,9))
        jaw = ramp(d,25,70)*ramp(h,-112,-96)*ramp(-h,60,84)*ramp(a,15,33)
        fair(mesh,p,.73*jaw+.21*mix)
        # Round the zygomatic arch back into the side of the face, then
        # ease the long plane linking the angle of the jaw and the chin.
        x,d,h = p.T.copy()
        a = abs(x)
        flank = ramp(a,40,58)*ramp(d,6,38)*ramp(70-a,0,5)
        p[:,0] += np.sign(x)*flank*(1.6*pad(60,-24,15,19)-.8*pad(57,-51,17,13))
        p[:,2] += .65*side*pad(52,-71,12,8)
        # Cup the tip and roll the lip pads off the philtrum.
        p[:,1] += front*(1.7*pad(6,-41,4,3)+.73*pad(7,-35,5,5)
                          +1.26*pad(12,-39,4,4)+.25*pad(0,-45,5,3))
        p[:,2] += front*(-.18*pad(5,-41,4,3)-1.05*pad(12,-41,3,3))
        p[:,1] += front*(-.34*pad(7,-73,9,4)+.94*pad(12,-61,8,5)
                         -.83*pad(0,-58,4,4)+.85*pad(21,-65,6,6)-.2*pad(5,-80,12,4))
        p[:,2] += front*(-.39*pad(1,-59,3,3)+.69*pad(6,-59,3,4)
                         -1.1*pad(8,-74,9,5)+.43*pad(20,-65,4,5))
        p[:,0] += np.sign(x)*front*(1.58*pad(11,-64,7,9)+.18*pad(20,-67,5,5))
        # Narrow the lateral lip seam and round the wings over the nostrils.
        p[:,0] -= np.sign(x)*front*1.35*pad(22,-66,8,9)
        p[:,2] -= front*(1.46*pad(8,-39,4,3.5)-.35*pad(4,-42,2,3))
        p[:,1] += front*(1.38*pad(8,-39,4,4)-.84*pad(14,-42,3,4))
        p[:,1] += front*(1.28*pad(22,-71,6,7)+.43*pad(7,-73,6,2.5))
        turn_cheek(p)
        mask = ramp(a,19,32)*ramp(d,14,60)*ramp(-h,33,60)*ramp(h,-115,-95)
        fair(mesh,p,.38*mask)
        mandible(mesh,p)
        x,d,h = p.T.copy()
        a = abs(x)
        p[:,1] += front*(1.4*pad(14,-85,8,7)+.51*pad(11,-74,6,4))
        p[:,2] -= front*(.7*pad(16,-100,9,7)+.54*pad(18,-67,5,4))
        # Restore the central break below the lower lip, retaining the
        # width of the chin pad and the oblique sweep into the jaw.
        p[:,1] -= front*(2.05*pad(9,-85,7,6.7)+.32*pad(0,-83,8,6))
        p[:,1] += front*(.43*pad(2,-77,7,2.2)+.62*pad(5,-96,7,4.5))
    # Carry attached fibres and folds with the skin.
    x,d,h = p.T.copy()
    a = abs(x)
    front = ramp(d,67,108)
    # Support the lower rim and keep the corner ahead of the globe.
    p[:,1] += front*(2.08*pad(46,1,6,7)+.71*pad(36,-8,11,4)
                     -.38*pad(31,-13,11,3.5))
    p[:,2] += front*(.37*pad(23,-3,6,4)-.21*pad(37,-4,5,3)
                     -.38*pad(24,4,5,3)+.27*pad(41,4,5,3))
    if not skin:
        p[:,1] -= front*(1.12*pad(46,1,6,4)+.48*pad(38,-4,8,3))
    p[:,2] += front*(.85*pad(31,5,8,3)-.58*pad(22,3,5,3)
                     -.18*pad(41,4,6,3)+.34*pad(32,-5,9,3))
    p[:,1] += front*(1.16*pad(30,8,15,4)-.74*pad(31,12,16,3)
                     +1.12*pad(20,13,9,10)+.42*pad(38,13,15,6))
    p[:,2] += front*(+.23*pad(22,18,14,5)+.27*pad(43,3,5,3))
    p[:,0] += front*np.sign(x)*(1.34*pad(18,-2,6,6)-.24*pad(46,1,5,4))


def turn_cheek(p):
    # The far outline in the three-quarter plate cuts across the cheek,
    # not through its widest point. Control displacement along that normal
    # separately from the frontal outline at the masseter.
    x,d,h = p.T.copy()
    a = abs(x)
    angle = np.degrees(np.arctan2(a,d-44.))
    fall = sections(-h, [0,10,20,30,40,50,60,70,80,90,100,110],
                    [[v] for v in (0,1.,1.4,1.25,1.9,3.1,4.5,5.65,6.65,6.15,3.25,0)])[:,0]
    centre = 41.-21.*ramp(-h,30,98)
    # Reduce the falloff on the ear side as the jaw slopes inwards.
    sweep = np.exp(-((angle-centre)/26.)**2)
    sweep *= ramp(d,30,63)*ramp(a,8,27)*ramp(np.hypot(a,d-44),40,63)
    fall *= sweep
    # Keep the corners of the mouth where the lip loops meet. Carry
    # more of the displacement in depth as the surface turns forward.
    mobile = np.exp(-((h+66.)/17.)**2)
    keep = ramp(a,18,38)
    p[:,0] -= np.sign(x)*.84*fall*(1.-mobile*(1.-keep))
    p[:,1] -= fall*(.55+.39*mobile*(1.-keep))

    edge = np.exp(-((a-61.)/14)**2-((h+48)/20.)**2)
    p[:,0] -= np.sign(x)*ramp(d,8,34)*2.78*edge
    p[:,0] -= np.sign(x)*ramp(d,8,25)*np.exp(-((a-62)/10.)**2-((h+45)/10.)**2)*2.3


def mandible(mesh,p):
    # The lower border rises towards the ear. Under it the skin rolls
    # back in to the neck. Keep the throat and ear attachment still.
    x,d,h = p.T.copy()
    a = abs(x)
    line = -61. - .46*(d-27.)
    offset = h-line
    band = ramp(d,8,36)*ramp(110-d,0,42)*ramp(a,21,47)
    roll = 1.53*np.exp(-((offset-2)/11)**2)-1.86*np.exp(-((offset+17)/15)**2)
    p[:,0] += np.sign(x)*band*roll
    p[:,2] += 1.02*band*np.exp(-((offset+11)/15)**2)
    # Extend the soft plane below the ear through the angle.
    ease = ramp(d,16,36)*ramp(80-d,0,24)*ramp(a,32,52)
    ease *= ramp(-h,22,44)*ramp(h,-110,-80)
    fair(mesh,p,.36*ease)
