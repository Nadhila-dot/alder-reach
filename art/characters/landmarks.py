"""Soft tissue cage in the fitted head's rest space. Millimetres, depth forward.

A row specifies an anatomical landmark and two displacements, one per wearer.
Sculpting uses the same interpolant for skin, oral cavity, lid margins and pivots.
The thin perioral controls need separate support from the broad skull changes.
"""
import numpy as np

# Right and left coordinates share a centreline but not the exact same heights.
# (distance from midline, height above eye plane, anterior depth, support radius)
# followed by (lateral, vertical, anterior) displacements for Finch, Rowan.
FORM = [
    ((0,48,115,42),(0,0,-.7),(0,0,1)),
    ((52,36,94,38),(1,0,.4),(-1,-1,-.7)),
    ((0,14,120,28),(0,1,-2.6),(0,-1,1.1)),
    ((27,17,116,26),(-.3,1,-3.7),(-.9,-1,-1.7)),
    ((49,16,104,24),(-.6,1,-1.8),(-1,-1,1.1)),
    ((0,0,120,22),(0,.7,-4.3),(0,1,-3.3)),
    ((17,0,107,22),(.4,.3,-.8),(.3,0,-2.3)),
    ((33,1,106,25),(-.5,0,-.25),(-1,0,-1.8)),
    ((49,1,99,25),(-1.6,-.4,.3),(-2,-.9,-1.1)),
    ((32,-12,106,20),(-.5,-.6,1.),(-1,-1,1.6)),
    ((51,-23,100,28),(1.9,.7,3.4),(.9,-1.4,2.5)),
    ((23,-26,111,24),(.8,.1,2.9),(1,-.5,1.2)),
    ((0,-20,132,27),(0,1.1,-4.6),(0,.7,-6.3)),
    ((0,-34,140,22),(.55,2.2,-6.2),(-1.3,-.3,-7.1)),
    ((12,-37,122,24),(.87,2.1,.1),(2.1,-.25,-.2)),
    ((6,-42,124,13),(.6,1.85,-1.45),(.7,-.4,-2.7)),
    ((0,-46,122,16),(0,1.35,-1.3),(0,0,-1.6)),
    ((32,-46,108,29),(1.2,1,1.6),(-.5,.2,-1.2)),
    ((54,-48,87,32),(1,2,-.3),(-1.1,1.,-2.)),
    ((58,-68,62,37),(1,3.,-1),(-2.1,-1.1,1)),
    ((0,-53,121,18),(0,1.7,-1.1),(0,.6,1.)),
    ((17,-55,116,21),(1.25,2,1.05),(-.55,.9,1.4)),
    ((0,-68,121,22),(0,2.5,1.7),(0,1.1,3.)),
    ((22,-67,110,24),(1.25,2.4,.64),(-1.2,1.6,1.15)),
    ((0,-81,114,21),(0,4,-1.25),(0,1.8,.8)),
    ((27,-82,107,26),(2.5,3.6,-.5),(-1.4,1.,2.3)),
    ((43,-84,88,32),(1.5,3.7,.4),(-2,1.6,1.3)),
    ((0,-100,118,41),(0,7.8,-3.7),(0,2.1,-1.75)),
    ((18,-100,109,29),(2.3,7.25,-.7),(.8,1.9,1.4)),
    ((0,-113,104,27),(0,7.85,-2.9),(0,2.6,-2.5)),
    ((0,-115,64,34),(0,4,-1.),(0,1,1.)),
]
MARGIN = [
    ((0,-59,122,9),(0,1.,1.1),(0,1,1.6)),
    ((5,-61,121,8),(.25,1.35,1.62),(.35,.75,1.1)),
    ((12,-64,119,9),(.3,1.,1.11),(.25,.76,.8)),
    ((0,-66,121,7),(0,.27,.6),(0,.16,.4)),
    ((7,-67,120,7),(.13,.2,.52),(.12,.1,.5)),
    ((0,-70,121,8),(0,-1.2,1.9),(0,-1.1,1.24)),
    ((11,-71,118,9),(.21,-.85,1.54),(.32,-1.1,1.6)),
    ((0,-76,117,8),(0,-.57,.36),(0,-1.2,.7)),
    ((21,-67,111,9),(.44,-.72,-.9),(.33,-.73,-1.25)),
    ((5,-54,120,6),(.26,.03,.43),(.05,.4,.65)),
    ((0,-55,121,6),(0,0,-.44),(0,0,-.4)),
    ((33,7,108,10),(0,.72,1.1),(0,.55,.87)),
    ((31,10,111,8),(0,.25,-.42),(0,.13,-.3)),
    ((33,-5,106,10),(0,.12,1.16),(0,.05,.9)),
    ((40,-6,105,9),(0,.1,1.01),(0,.17,1.1)),
    ((17,-2,106,8),(.35,-.36,.16),(.24,-.31,.19)),
    ((8,-41,121,7),(.26,0,-.78),(.3,0,-.8)),
]

def _brushes(table,male):
    controls=[]
    deltas=[]
    for row in table:
        (x,y,d,r),delta=row[0],row[1+int(male)]
        for sign in ([1,-1] if x else [1]):
            dx,dy,dz=delta
            if x and table is FORM:
                if y>6:dy+=.73*sign
                if y<-80:dx-=.67*sign
                if -80<y<-55:dy+=sign*(.37 if male else -.9)
                if x>42:dz+=sign*.65
            controls.append((sign*x,y,d,r))
            deltas.append((dx*sign,dy,dz))
    control=np.array(controls)
    def kernel(p):
        q=(p[:,None,:]-control[:,:3])/control[:,3,None]
        t=np.sqrt(np.einsum('ijk,ijk->ij',q,q))
        return np.maximum(0,1-t)**4*(1+4*t)
    amplitudes=np.linalg.solve(kernel(control[:,:3])+np.eye(len(controls))*.03,deltas)
    return lambda p:kernel(p)@amplitudes

def fit(hero,layers):
    primary,margin=[_brushes(t,hero.male) for t in (FORM,MARGIN)]
    scale=np.array([1.078,1.,1.09]) if hero.male else np.ones(3)
    origin=np.array((0.,1.707 if hero.male else 1.620,0.))
    def apply(points,rigid=False):
        local=(np.array(points)[:,[0,2,1]]-origin)*1000/scale
        result=local.copy()
        if rigid:
            # Translate both globes as units. Never deform the rotating iris.
            for sign in [-1,1]:
                result[local[:,0]*sign>0]+=primary(np.array([[sign*33.,1.,106.]]))[0]
        else:
            for i in range(0,len(points),512):
                p=local[i:i+512]
                result[i:i+512]+=primary(p)+margin(p)
            resting_planes(result,hero.male)
        if hero.male:rowan_portrait(result,rigid)
        else:finch_portrait(result,rigid)
        return (result*scale*.001+origin)[:,[0,2,1]].tolist()
    for mesh in layers:
        mesh.xyz=apply(mesh.xyz,mesh.name=='Eyes')
    for key,(p,parent) in list(hero.bones.items()):
        if parent!='Head':continue
        q=apply([(p[0],p[1]-.012,p[2]+.021)],key.startswith('Eye'))[0]
        hero.bones[key]=((q[0],q[1]+.012,q[2]-.021),parent)


def resting_planes(p, male):
    """Continuous plane changes in mm after the local landmark fit.

    Keep the lids and the surrounding tissue on the same deformation field.
    The globe remains spherical. Narrow support in depth prevents an alar
    change affecting the mouth interior or the underside of the jaw.
    """
    x,y,z=p.T.copy()
    a=abs(x)
    left=np.tanh(x*.22)
    def plane(u,v,w,h):
        return np.exp(-((a-u)/w)**2-((y-v)/h)**2)
    front=np.clip((z-62.)*.032,0.,1.)
    # Orbital rim. Tip the outer canthus, soften the horizontal shelf under
    # the brow, and carry the lower lid a little farther over the cheek.
    orbit=plane(34,1,21,14)
    p[:,1]+=front*((a-31)*.064*orbit+(.78+left*.47)*plane(28,5,13,5))
    # Let the inner brow rise while the tail wraps back toward the temple.
    p[:,1]+=front*((1.35+.63*left)*plane(19,16,13,7)-1.12*plane(51,18,12,7))
    p[:,2]+=front*(1.10*plane(32,-7,14,4)-.44*plane(29,-13,16,5))
    p[:,2]-=front*((2.29 if male else 1.38)*plane(26,16,22,8)+.85*plane(48,12,12,8))
    # Nasal bones, tip and two wings. Soften the shadow cast by the tip
    # over the philtrum, keeping an actual trough on each side of the ridge.
    bridge=plane(0,-12,7,22)
    nose=plane(0,-34,13,13)
    p[:,0]-=x*(.116 if male else .051)*nose
    p[:,2]+=front*(1.68*bridge-1.12*plane(10,-16,5,16)+2.55*plane(13,-36,5,5))
    p[:,2]+=front*(1.02*plane(0,-38,3,6)-1.92*plane(7,-40,3.7,3.3))
    # Round the underside into the nostril wings. Ease the abrupt flat
    # of the donor's nose tip into the two lateral cartilage planes.
    p[:,2]+=front*(1.54*plane(7,-33,5,6)-1.71*plane(0,-32,7,6)
                     -.88*plane(18,-35,3.5,7))
    p[:,1]-=front*(1.66 if male else 1.94)*nose
    # Upper lip rolls toward the light, corners turn into the cheek instead
    # of rounding forwards like the middle. Carry the oral lining as well.
    mouth=plane(0,-65,28,14)
    side=plane(20,-66,9.3,7.1)
    p[:,0]+=front*x*mouth*(-.145 if male else .044)
    p[:,1]+=front*((y+65.)*(.36 if male else .28)*mouth
                     -side*((4.9 if male else 3.31)+left*.46)-.51*plane(0,-64,4,3))
    p[:,2]+=front*(1.03*plane(6,-60,12,5)+.49*plane(4,-69,13,4)
                     -2.24*side-.69*plane(2,-77,12,4))
    p[:,2]+=front*(1.4*plane(23,-59,12,12)-.96*plane(20,-49,5,8))
    # Volume at the lower zygoma and the masseter. Finch has a rounded
    # transition down to a short chin. Rowan retains the broader angle.
    if not male:
        p[:,0]+=left*(3.12*plane(29,-76,24,23)+1.7*plane(48,-51,16,23))
        p[:,1]+=front*(3.84*plane(1,-106,39,19)+1.9*plane(38,-84,17,20))
        p[:,2]+=front*(3.4*plane(36,-40,20,21)-2.6*plane(1,-94,23,16))
        p[:,0]-=left*1.76*plane(26,-90,21,14)
    else:
        # Across Rowan's lower lip the old cage fell 3 mm before turning
        # up sharply at the commissures. Level that fold in *fitted* space.
        # Both rims and the lining receive the same correction.
        x,y,z=p.T.copy()
        a=abs(x)
        cheek=plane(16,-69,7.4,9)
        corner=plane(25,-68,4.5,6)
        p[:,1]+=front*(1.82*cheek-1.46*corner-.72*plane(2,-66,8,10))
        p[:,2]+=front*(.55*plane(5,-57,2.6,5)-.76*plane(0,-56,3.8,7)
                        -.91*plane(0,-61,15,6)+.83*plane(8,-72,12,5))
        p[:,0]+=left*(2.63*plane(48,-68,23,24)-.91*plane(51,-22,12,21))
        p[:,2]+=front*(2.3*plane(27,-32,21,19)-1.55*plane(4,-97,17,14))
        p[:,1]+=front*(2.86*plane(11,-106,36,19)+1.23*plane(42,-88,21,17))

def finch_portrait(p,rigid):
    """Carry socket, lashes, iris and eye pivot together. Distances in mm."""
    x,y,z=p.T.copy()
    side=np.sign(x)
    # Translate each eye with its rotation centre. The socket below has
    # a constant offset through the mobile rims, blending into the temples.
    inset=1.03
    advance=.36
    if rigid:
        p[:,0]-=side*inset
        p[:,2]+=advance
        p[:,1]-=.82
        return
    a=abs(x)
    def patch(u,v,w,h):
        return np.exp(-((a-u)/w)**2-((y-v)/h)**2)
    def smooth(t):
        t=np.clip(t,0,1)
        return t*t*(3.-2.*t)
    front=smooth((z-57.)/36.)
    # Keep the original globe, canthi and blinking rim together. Soften the
    # lower orbital shelf and carry the cheek up to the outer corner.
    p[:,2]+=front*(1.52*patch(28,-13,13,7)+1.3*patch(44,-24,16,14)
                   -.78*patch(32,13,19,6)+.62*patch(18,19,11,8))
    # Lower the centre of the upper lip onto the lower one, then curl the
    # outer ends out of the seam. These fields include the lining.
    p[:,1]+=front*((1.34+.35*side)*patch(20,-66,9,9)-.52*patch(1,-61,4,5)
                   +.36*patch(6,-61,4,4)-.91*patch(1,-63,14,4))
    p[:,2]+=front*(.48*patch(4,-55,2.6,6)-.43*patch(0,-54,3.6,6)
                   -.95*patch(21,-66,5,5)-.85*patch(7,-67,18,4))
    # Separate the tip from the alae while preserving the bridge.
    tip=front*smooth((z-109.)/18.)
    p[:,2]+=tip*(3.79*patch(0,-33,6.6,10)-2.23*patch(10,-33,5.7,7.))
    p[:,2]-=front*(1.26*patch(0,-34,18,17)+.74*patch(0,-21,9,18))
    p[:,2]+=front*(.58*patch(12,-41,4,6)-.87*patch(18,-39,4.1,6))
    p[:,1]+=front*(1.01*patch(0,-37,10,9)-.43*patch(14,-41,4,6))
    p[:,0]-=side*front*1.15*patch(32,-79,19,22)
    p[:,2]+=front*(1.32*patch(6,-93,19,11)-.94*patch(1,-77,16,6))

    # Leave a light break where the bridge meets the brow. Recess the
    # side walls more than the centre and turn the alae into the cheek.
    p[:,2]-=front*(2.28*patch(2,-18,10,19)+2.87*patch(9,-32,5.8,13)
                   +1.33*patch(0,-35,14,12)+1.32*patch(15,-42,3.3,5.4))
    p[:,1]+=front*(1.81*patch(0,-36,12,8)+.83*patch(8,-42,6,6))
    # Ease tension above the mouth and support the chin in profile.
    p[:,2]+=front*(2.94*patch(4,-91,22,16)-2.05*patch(4,-60,23,15)
                   -.87*patch(4,-49,10,6)+.56*patch(17,-69,10,6))
    p[:,1]+=front*(.95*patch(17,-65,8,6)+.48*patch(5,-59,3.7,4)
                   -.94*patch(8,-71,12,5))
    p[:,0]+=front*side*.95*patch(18,-66,12,9)
    p[:,1]-=front*(1.52*patch(13,18,13,8)-.45*patch(36,20,11,8))
    # Bind-space planes shared by the face, lashes, teeth and controls.
    socket=front*smooth((a-4.)/11.)*smooth((63.-a)/13.)*smooth((29.-abs(y))/19.)
    p[:,0]-=side*inset*socket
    p[:,2]+=advance*socket
    # Give the brow tail a small rise and soften the shelf at the root.
    p[:,1]+=front*(-2.05*patch(24,19,23,9)-1.44*patch(44,19,17,11)
                  +.58*patch(47,1,10,8)+.46*patch(31,6,11,4))
    p[:,2]+=front*(-2.09*patch(21,17,27,11)-1.61*patch(43,19,16,10)
                  -1.34*patch(0,6,11,14)+1.71*patch(34,-13,20,9))
    # Lift the cheek apex out of the lower face. Keep the soft tissue
    # beside the nose separate from the much broader cheekbone.
    p[:,2]+=front*(.38*patch(45,-22,21,21)+3.98*patch(41,-54,20,23)
                  +1.35*patch(18,-18,9,14)-.53*patch(21,-54,7,14))
    p[:,0]+=side*front*(.29*patch(56,-19,13,18)-1.58*patch(57,-48,18,21))
    # Narrow the bridge and roll the nasal tip down into the septum.
    nasal=front*smooth((z-96.)/21.)
    p[:,0]-=x*nasal*(.078*patch(6,-22,10,24)+.082*patch(13,-37,9,10))
    p[:,2]+=nasal*(-1.85*patch(9,-16,6.5,19)-3.54*patch(6,-32,9.4,10)
                  -1.2*patch(1,-35,15,9)+1.62*patch(12,-38,5.6,5.8))
    p[:,1]-=nasal*(2.14*patch(1,-36,11,13)+1.94*patch(13,-39,9,9))
    # Pull the dental arch back as one volume. Taper the lower cheek
    # into the mandible, retaining support at the point of the chin.
    p[:,2]+=front*(-2.05*patch(0,-62,38,21)+2.21*patch(1,-92,26,16)
                  +1.72*patch(25,-78,21,19))
    jaw=smooth((z-9.)/47.)*smooth((75.-a)/17.)
    p[:,0]-=side*jaw*(3.84*patch(49,-67,19,24)+1.58*patch(31,-88,16,17)
                       -.66*patch(19,-95,12,13))
    p[:,1]+=jaw*(1.68*patch(40,-86,20,23)+1.85*patch(10,-103,23,14))

    # Narrow the throat below the mandibular angle. The paired muscle
    # ridges run obliquely down and forward from the mastoid to the scarf.
    throat=smooth((-y-73.)/45.)*(1.-smooth((-y-166.)/29.))
    muscle=patch(38,-127,24,53)*np.exp(-((z-10.+.69*(y+106.))/8.5)**2)
    p[:,0]+=side*throat*(2.4*muscle-a*.148)
    p[:,2]+=throat*(3.5+4.5*smooth((11.-z)/53.)-.05*z)


    # Three-view registration in mm, measured in the deformed eye frame.
    # The mouth interior, facial hinges and hair-bearing skin share this map.
    x,y,z=p.T.copy()
    a=abs(x)
    front=smooth((z-34.)/44.)
    bridge=patch(0,1,12,27)
    tip=patch(0,-33,9.5,12)
    # Carry the forehead into the radix and expose the nostril sill.
    p[:,2]+=front*(5.6*patch(0,30,48,29)+4.8*bridge+3.9*patch(0,-17,10,16)
                   +5.8*tip+6.84*patch(10,-38,6.5,7.8)-2.47*patch(17,-36,5,8)
                   -4.9*patch(24,-33,10,20)+1.85*patch(0,-45,6,4)+1.66*patch(9,-41,5,4))
    p[:,1]+=front*(-.61*tip+1.51*patch(8,-41,7,4))
    p[:,0]-=front*side*(.14*patch(12,-40,9,8)-1.4*patch(14,-35,5,8))
    # Lower the medial brow, preserving clearance at the mobile upper rim.
    orbital=smooth((y-4.)/11.)
    p[:,1]-=front*(orbital*(5.33*patch(16,17,20,18)+1.76*patch(40,21,14,18)+.047*x*patch(32,20,26,15))
                   +1.22*patch(18,-3,8,7)+1.34*patch(32,-5,12,4.4)-1.31*patch(31,5,10,4.8))
    p[:,0]+=side*front*(.52*patch(35,0,21,12)-1.21*patch(47,0,7,8)+.68*patch(17,0,6,6))
    p[:,2]+=front*(-.97*patch(24,15,23,9)+1.16*patch(34,7,11,3.4)-1.17*patch(44,-26,17,20))
    # Ease the zygoma into a rounder mandibular arc. Recede the mental pad.
    p[:,0]+=side*smooth((z-12.)/52.)*(5.07*patch(39,-79,20,20)-3.89*patch(61,-54,16,18))
    p[:,2]-=front*(2.9*patch(1,-86,26,16)+4.24*patch(22,-68,10,10))
    p[:,1]-=front*(3.7*patch(21,-65,10,11)+.45*patch(2,-65,12,6)
                   +2.53*patch(0,-72,13,4.3)+2.52*patch(3,-92,21,9))
    p[:,2]+=front*(4.97*patch(2,-59,14,6)+2.42*patch(3,-73,11,4))
    # Separate the alar fold from the cheek and round the lip pads.
    p[:,2]+=front*(1.03*patch(12,-37,4.6,5.2)-1.36*patch(8,-43,3.9,2.8)
                   +.72*patch(5,-60,4,4)+.84*patch(7,-71,6,4))
    p[:,1]+=front*(.83*patch(6,-58,4,3.8)+.89*patch(12,-36,6,7))
    # Level the underside behind the point of the chin.
    p[:,1]+=smooth((z-47.)/33.)*patch(0,-104,37,11)*(-1.55+3.62*smooth((108.-z)/26.))
    p[:,2]+=front*3.78*patch(0,-99,22,8)
    # Constrain the pinna and studs as a unit. Tuck the occiput under the tie.
    ear=smooth((a-57.)/11.)*(1.-smooth((z-32.)/32.))*smooth((y+63.)/21.)
    p[:,0]-=side*ear*2.26
    p[:,1]+=ear*1.1
    p[:,2]+=ear*3.0+18.*smooth((-z-16.)/83.)*smooth((y+113.)/78.)


def rowan_portrait(p,rigid):
    # Recess the globes and narrow the wide-set sockets. The scar-side
    # brow stays higher, with more weight in the lid beneath it.
    x,y,z=p.T.copy()
    side=np.sign(x)
    if rigid:
        p[:,0]-=side*1.68
        p[:,2]-=1.84
        return
    a=abs(x)
    def plane(u,v,w,h):
        return np.exp(-((a-u)/w)**2-((y-v)/h)**2)
    front=np.clip((z-55.)/42.,0.,1.)
    orbit=front*np.clip((a-3.)/13.,0.,1.)*np.clip((62.-a)/13.,0.,1.)*np.clip((24.-abs(y))/16.,0.,1.)
    p[:,0]-=side*orbit*1.68
    p[:,2]-=orbit*1.84
    p[:,1]+=front*(.72*plane(41,2,9,7)-(.52+.27*side)*plane(31,7,14,6)
                   +.66*plane(28,-6,12,4)-2.31*plane(19,17,11,10)+(.96+.31*side)*plane(40,20,13,8))
    p[:,2]+=front*(1.21*plane(25,-9,17,5)-1.83*plane(15,-12,13,6)
                    +.74*plane(23,9,18,8)-1.25*plane(38,15,15,8))
    # Project the offset bridge, break the shadow below each wing
    # and retain a small ridge beneath the left cheekbone.
    p[:,0]-=side*front*(1.47*plane(12,-33,11,21)+1.04*plane(19,-42,10,8))
    p[:,2]+=front*(4.92*plane(1,-32,7,14)-1.83*plane(11,-33,6,9)
                    +1.36*plane(15,-41,5,4)-1.51*plane(21,-44,5,8)
                    -1.71*plane(2,-57,18,17)+.84*plane(0,-88,15,14))
    p[:,1]+=front*(1.13*plane(1,-39,11,7)+(.62-.56*side)*plane(18,-66,8,7))
    p[:,2]+=front*(.82*plane(37,-26,19,12)-(1.65+.35*side)*plane(43,-49,19,17))
    p[:,0]-=side*np.clip((z-6.)/56.,0.,1.)*(1.8*plane(48,-65,23,13)+1.1*plane(42,-90,24,12))
    # A little more overlap of the mobile lip at rest. Its lining
    # follows the same offset when the jaw eases open.
    p[:,1]+=front*(.74*plane(6,-71,16,5)-.82*plane(6,-63,17,4))
    throat=np.clip((-y-95.)/40.,0.,1.)
    p[:,0]*=1.-.077*throat
