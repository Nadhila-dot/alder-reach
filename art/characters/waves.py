"""Finch's tied chestnut waves, in mm about (0,1600,0), facing -Z.

Each row starts at the short, off-centre part or a growth line and ends
inside the binding. Fans interpolate across neighbouring rows. Project
them on the fitted cranium, then release the forelocks and the long fall.
"""
from math import pi, tau, sin, cos
from mathutils import Vector as V
from studio import clamp, spline


# From the front edge to the centre of the crown. Keep the stud exposed.
TUCK = [
    [(-59,37,-69),(-65,33,-67),(-69,32,-53),(-75,34,-31),(-79,30,-8),(-76,19,25),(-62,6,53),(-45,3,76),(-23,6,95),(-12,9,112),(0,13,124)],
    [(-40,62,-90),(-52,55,-91),(-61,45,-75),(-72,42,-50),(-80,40,-16),(-78,33,23),(-63,21,56),(-43,13,78),(-30,10,94),(-12,14,112),(-2,15,124)],
    [(-18,75,-97),(-32,78,-101),(-50,68,-89),(-67,57,-65),(-79,54,-31),(-80,49,9),(-69,37,48),(-51,26,74),(-33,20,94),(-13,18,112),(-4,17,123)],
    [(-16,89,-88),(-35,95,-88),(-54,86,-74),(-69,75,-49),(-77,66,-13),(-74,55,29),(-63,45,58),(-47,35,80),(-33,29,94),(-14,22,111),(-3,18,123)],
    [(-12,106,-65),(-29,112,-68),(-49,103,-52),(-61,93,-31),(-66,85,0),(-64,72,37),(-55,58,61),(-44,45,81),(-28,34,95),(-11,25,111),(-1,21,123)],
    [(-9,111,-43),(-23,123,-39),(-36,119,-23),(-47,107,3),(-52,92,28),(-48,80,49),(-42,65,71),(-35,53,86),(-23,40,98),(-9,29,110),(2,23,123)],
    [(-5,114,-23),(-9,128,-16),(-14,128,1),(-18,116,25),(-21,102,46),(-21,87,67),(-18,70,82),(-13,53,94),(-8,39,100),(-4,28,112),(3,23,124)]
]

SWEEP = [
    [(59,30,-67),(66,33,-63),(71,34,-50),(76,34,-31),(78,28,1),(74,17,31),(64,8,56),(45,1,78),(30,4,94),(19,10,111),(8,12,124)],
    [(38,57,-94),(50,57,-90),(62,44,-79),(74,39,-49),(79,34,-17),(78,25,24),(65,15,56),(47,9,77),(34,10,96),(19,13,111),(9,13,125)],
    [(-16,75,-97),(4,83,-114),(28,70,-110),(54,52,-94),(76,45,-63),(84,43,-17),(80,34,30),(60,24,69),(38,17,91),(19,16,111),(11,17,125)],
    [(-15,89,-92),(7,100,-112),(36,92,-98),(62,70,-79),(80,58,-43),(85,52,2),(76,46,44),(57,34,75),(35,25,96),(21,19,112),(11,20,125)],
    [(-12,101,-75),(8,119,-91),(36,110,-79),(59,93,-57),(73,79,-22),(76,67,14),(65,52,51),(54,41,78),(37,33,94),(21,24,111),(9,22,124)],
    [(-9,111,-56),(6,129,-62),(30,126,-43),(47,116,-19),(56,101,11),(56,82,41),(51,65,65),(41,50,86),(30,38,98),(17,28,110),(6,24,123)],
    [(-6,115,-35),(-1,129,-27),(12,130,-7),(23,121,21),(29,107,44),(29,86,68),(23,70,83),(18,55,95),(13,42,101),(10,30,111),(5,25,124)]
]

# Small temple curtains are independent of the swept-back sections.
LOCKS = [
    [(-18,74,-99),(-6,89,-116),(16,84,-121),(37,66,-115),(57,52,-101),(69,37,-94),(72,21,-92),(65,0,-94),(61,-24,-98),(59,-58,-99)],
    [(-14,89,-92),(7,104,-111),(31,96,-116),(49,73,-111),(66,53,-101),(78,33,-79),(78,5,-68),(73,-23,-80),(75,-54,-78),(87,-73,-59)],
    [(-12,96,-83),(13,112,-104),(39,97,-106),(62,76,-91),(79,59,-75),(85,34,-55),(78,1,-52),(82,-34,-60),(92,-59,-46),(82,-86,-41)]
]
TUFT = [
    [(-18,74,-98),(-26,83,-109),(-41,77,-103),(-52,65,-93),(-60,45,-83),(-65,23,-72),(-63,-9,-80),(-56,-41,-89)],
    [(-17,80,-95),(-31,90,-103),(-47,77,-99),(-59,65,-86),(-66,44,-73),(-69,18,-61),(-65,-8,-69),(-73,-31,-55)]
]


# The part terminates on the crown. Cross both side fans with long
# sections from a short distance inside the hairline to the knot.
CROWN = [
    [(-22,76,-92),(-35,96,-84),(-49,109,-57),(-51,110,-14),(-44,107,28),(-39,93,57),(-32,74,79),(-23,51,96),(-16,36,105),(-7,25,115),(1,18,124)],
    [(-19,75,-98),(-23,95,-92),(-27,117,-65),(-25,125,-26),(-19,124,15),(-19,107,54),(-16,85,80),(-9,63,97),(-3,43,108),(-1,28,116),(3,19,122)],
    [(-17,74,-98),(-15,91,-96),(-9,113,-72),(-6,129,-41),(-2,129,3),(3,119,42),(5,97,71),(3,68,94),(5,45,109),(6,28,117),(5,20,123)],
    [(-16,76,-99),(-6,94,-103),(6,116,-81),(15,128,-47),(23,128,-5),(27,111,35),(26,90,68),(24,64,94),(17,46,107),(10,29,116),(7,19,124)],
    [(-12,74,-97),(13,94,-105),(31,108,-84),(39,117,-50),(43,115,1),(48,96,35),(46,78,61),(39,57,87),(31,39,103),(17,27,114),(9,17,123)]
]


def comb(card,surface,rng):
    rand=rng.uniform
    centre=V((0,1.616,-.012))

    def emit(path,width,layer,chain=None,fringe=False,fit=False,lift=0.):
        points=[]
        for j,p in enumerate(spline(path,4)):
            q=V((p[0]*.001,1.6+p[1]*.001,p[2]*.001))
            if fit:
                # Cast inward to avoid sampling the mouth, lids or inner scalp.
                n=(q-centre).normalized()
                hit=surface.ray_cast(centre+n*.19,-n,.15)[0]
                if hit is not None:
                    t=j/(4*(len(path)-1))
                    rise=clamp(t/.11)
                    end=clamp((.94-t)/.13)
                    clearance=(q-hit).dot(n)
                    d=min(.022,max(.003,clearance*.81))*rise+.001*(lift*rise-1.4*(1.-rise))
                    # Lift short sections over the forehead and behind the ears.
                    if j>1 and q.z<-.072:d+=.0018*rise
                    if q.y<1.583:
                        d*=.66
                    q=q.lerp(hit+n*d,end)
            # Follow the new occipital curve into the knot. Keep the lifted
            # silhouette continuous through the part, flyaways and ponytail.
            top=clamp((q.y-1.65)/.065)
            back=clamp((q.z-.012)/.099)
            back=back*back*(3.-2.*back)
            q.x*=1.+.059*clamp((q.y-1.61)/.06)
            q.y+=.006*top+.006*back
            # The occipital mass must fill the approach to the binding.
            if not (chain and chain.startswith('Back')):
                q.z+=.011*back*clamp((q.y-1.610)/.020)
                q.z+=.003*clamp((-q.z-.071)/.026)*clamp((q.y-1.647)/.024)
            ear=clamp((abs(q.x)-.062)/.009)*clamp(1.-abs(q.z+.019)/.037)
            q.y+=ear*max(0.,1.641-q.y)*clamp((q.y-1.574)/.026)
            q.x*=1.-.085*ear*clamp((1.641-q.y)/.014)
            q.z-=.022*back+.005*top+.010*clamp((q.z-.056)/.056)+.009*clamp((q.z-.105)/.054)
            points.append(q)
        tile=4*(3 if fringe else layer)+rng.randrange(4)
        card(points,.001*width,(.37,.03,1.),layer,tile,chain,fringe)

    def fan(rows,count,chain=None,fit=False):
        for layer,rate,w,lift in [(0,1.,19,-.6),(1,.91,10,2.1),(2,.76,6,4.1),(2,.65,.62,6.2)]:
            n=int(count*rate)
            fringe=w<1.
            for i in range(n):
                t=(i+rand(.09,.91))/n*(len(rows)-1)
                k=int(t)
                knots=[]
                phase=rand(0,tau)
                wave=rand(2.1,6.) if not fringe else rand(2.,10.2)
                length=len(rows[k])
                for j,(a,b) in enumerate(zip(rows[k],rows[k+1])):
                    f=j/(length-1)
                    x,y,z=V(a).lerp(V(b),t-k)
                    wiggle=wave*sin(f*pi)*sin(phase+f*9.7)
                    thickness=rand(-.7,.7)+lift
                    knots.append((x+wiggle+thickness*x/95.,
                                  y+wiggle*.73+thickness*max(0.,y)/110.,
                                  z+thickness*z/110.+wiggle*.36))
                if chain:
                    # Never end an entire curtain at the same height.
                    trim=rand(-16.,12.)
                    knots=[(x,y+trim*(j/(length-1))**4,z) for j,(x,y,z) in enumerate(knots)]
                emit(knots,w*rand(.71,1.21),layer,chain,fringe,fit,lift+rand(-1.3,1.5))

    # Short transverse tufts cross the root seam below the lifted crown.
    for s in [-1,1]:
        for i in range(13):
            x=rand(-21.,-10.)
            z=rand(-99.,-76.)
            path=[(x-s*8,74,z-4),(x-s*4,83,z-10),(x+s*10,99,z-7),
                  (x+s*27,103,z+2),(x+s*41,95,z+20)]
            emit(path,rand(3.,6.),2,fit=True,lift=rand(-3.,.1))
    fan(CROWN,27,fit=True)
    fan(TUCK,41,fit=True)
    fan(SWEEP,51,fit=True)
    for s,side in [(-1,'R'),(1,'L')]:
        nape=[
            [(69,14,14),(76,12,26),(73,-4,42),(65,-16,59),(51,-16,77),(37,-6,95),(19,7,110),(7,11,124)],
            [(62,-12,18),(70,-17,36),(62,-33,53),(53,-38,67),(41,-29,83),(35,-13,95),(18,4,112),(6,10,124)],
            [(43,-40,28),(50,-49,45),(44,-58,63),(37,-52,75),(30,-38,88),(27,-17,96),(13,5,111),(4,9,124)],
            [(1,-51,40),(1,-62,60),(6,-64,70),(9,-59,82),(12,-43,91),(10,-19,97),(4,0,110),(0,9,124)]]
        fan([[(s*x,y,z) for x,y,z in row] for row in nape],23,fit=True)
        # A few free curls in front of the ear and along the neckline.
        for path in [[(61,43,-59),(70,30,-54),(72,15,-46),(68,-4,-48),(72,-18,-43),(79,-23,-36)],
                     [(66,12,13),(79,4,20),(78,-15,32),(67,-33,44),(64,-59,43),(72,-79,31)],
                     [(56,-26,34),(63,-41,48),(57,-68,59),(43,-83,60),(43,-108,65),(54,-117,73)]]:
            for i in range(9):
                knots=[(s*x+rand(-2.2,2.2),y+rand(-9.,8.)*j/6,z+rand(-2.3,2.3)) for j,(x,y,z) in enumerate(path)]
                emit(knots,rand(2.,5.) if i<4 else rand(.37,.76),2,
                     ('Temple' if path[0][2]<0 else 'Side')+side,i>=4)
    # Framing strands emerge separately from the dark mass. Taper the
    # forelock into separated strands once it passes the cheekbone.
    for path,n,side in [(LOCKS,12,'L'),(TUFT,6,'R')]:
        for i in range(n*3):
            t=rand(0.,len(path)-1.)
            j=int(t)
            loose=rand(-3.,4.)
            end=rand(-28.,17.)
            knots=[]
            for k,(a,b) in enumerate(zip(path[j],path[j+1])):
                u=k/(len(path[j])-1)
                x,y,z=V(a).lerp(V(b),t-j)
                bend=sin(pi*u)
                knots.append((x+loose*sin(10*u),y+end*u**4+rand(-2.,2.),
                              z-7.*bend+loose*cos(5*u)))
            layer=1 if i<n//2 else 2
            emit(knots,rand(1.9,6.1) if i<2*n else rand(.4,.82),layer,'Temple'+side,i>=2*n)
    # Rooted short combs bridge the forehead, with varied lengths and
    # a few flyaway tips over the break where the direction reverses.
    for s in [-1,1]:
        for i in range(46):
            x=rand(-16.,54.) if s>0 else rand(-52.,-15.)
            y=80.-abs(x)*.46+rand(-6.,6.)
            path=[(x,y,-105.+abs(x)*.28),(x+6*s,y+11,-113+abs(x)*.29),
                  (x+14*s,y+19,-108+abs(x)*.22),(x+23*s,y+24,-93+abs(x)*.32),
                  (x+29*s,y+19,-64+abs(x)*.41)]
            emit(path,rand(1.7,4.) if i<24 else rand(.37,.7),2,None,i>=24,True,rand(-2.,2.))
        for i in range(22):
            # The nape lifts from behind the ear rather than stopping
            # along the outline of the skull.
            x=rand(35.,66.)
            y=rand(-64.,-20.)
            path=[(s*x,y,23),(s*(x+5),y-2,38),(s*(x+6),y+4,56),
                  (s*55,y+17,74),(s*36,y+35,92),(s*18,6,109),(s*5,13,121)]
            emit(path,rand(3.,9.) if i<14 else .66,2,None,i>=14,True,rand(3.,7.))


    # Delicate individual strands break the silhouette, including a few
    # which cross the forehead outside the principal lock.
    for path,side in [(LOCKS[0],'L'),(TUFT[0],'R')]:
        s=1 if side=='L' else -1
        for i in range(18):
            loose=rand(1.,14.)
            knots=[]
            for j,(x,y,z) in enumerate(path):
                f=j/(len(path)-1)
                gap=sin(f*pi)*loose
                knots.append((x-s*gap*.64,y-gap+rand(-3.,3.),z-gap*.95-rand(1.,3.)))
            emit(knots,rand(.36,.76),2,'Temple'+side,True)
    # Longer broken accents along one cheek. Shift at the temples, then
    # pass in front of the jaw so they remain visible in three-quarter.
    for strand in range(33):
        path=[(-17,74,-100),(-1,91,-117),(22,83,-116),(44,62,-112),
              (54,42,-110),(56,19,-105),(52,-3,-105),(49,-26,-107),
              (53,-54,-98),(47,-74,-92)]
        width=rand(.34,.75) if strand>=11 else rand(1.26,3.4)
        phase=rand(0,tau)
        shift=rand(-5.,4.)
        end=rand(-19.,17.)
        knots=[(x+shift+j*.73*sin(phase+.81*j),y+end*(j/9.)**3,
                z+2.8*cos(phase+j)-1.) for j,(x,y,z) in enumerate(path)]
        emit(knots,width,1 if strand<2 else 2,'TempleL',strand>=11)
    # The fringe has both broad locks and genuinely translucent
    # individual hairs. Break the hard silhouette at each hairline.
    for s in [-1,1]:
        side='R' if s<0 else 'L'
        for path in [
            [(67,35,-58),(72,25,-52),(71,12,-44),(67,-7,-48),
             (65,-21,-51),(69,-32,-44),(72,-33,-37)],
            [(59,-19,32),(61,-41,42),(58,-56,49),(54,-73,48),
             (53,-84,52),(59,-105,60),(53,-124,52)]]:
            for i in range(21):
                seed=rand(-pi,pi)
                fall=rand(.79,1.24)
                knots=[(s*(x+2.3*sin(j*.91+seed)),y*fall,z+3.3*cos(j+seed))
                       for j,(x,y,z) in enumerate(path)]
                emit(knots,rand(.42,.69) if i>=6 else rand(1.47,3.87),2,
                     ('Temple' if path[0][2]<0 else 'Side')+side,i>=6)
        for i in range(36):
            seed=rand(-pi,pi)
            h=rand(69,81)
            x=rand(-20.,-8.)
            path=[(x,h,-101),(x+14*s,h+9,-111),(x+29*s,h+9,-111),
                  (x+44*s,h+6,-98),(x+54*s,h-6,-87),(x+64*s,h-20,-69)]
            emit([(x,y+2*sin(seed+j),z+cos(seed+j)) for j,(x,y,z) in enumerate(path)],
                 rand(.31,.56) if i>=4 else rand(1.3,2.3),2,None,i>=4,True,rand(-.7,2.))
    tail(emit,rng)

    # The diagonal above each ear breaks into separate sections before
    # the nape. Keep the top of the helix visible through short loose ends.
    for s,side in [(-1,'R'),(1,'L')]:
        for i in range(30):
            drape=rand(.4,1.3)
            phase=rand(0,tau)
            shift=rand(-3.,3.)
            path=[(39,55,-91),(56,44,-81),(68,34,-66),(75,26,-43),
                  (78,23,-23),(80,21,1),(77,11,22),(73,6,36),(62,0,62)]
            knots=[]
            for j,(x,y,z) in enumerate(path):
                f=j/(len(path)-1)
                dip=sin(f*pi)
                knots.append((s*(x+shift+2.8*sin(phase+f*8.)),y-dip*(9.*drape+3.*cos(phase+f*7.)),z+shift))
            emit(knots,rand(.32,.61) if i>9 else rand(1.23,3.75),2,None,i>9,True,rand(.22,3.))
        # Interrupt the comb direction at the temples with fine new
        # growth. Run these back from the hairline in uneven clusters.
        for i in range(26):
            t=rand(.17,1.)
            x=-16.+s*t*(76. if s>0 else 47.)
            h=75.-abs(x)*.47+rand(-9.,1.)
            z=-109.+.0084*x*x
            path=[(x-1.*s,h,z),(x+4.*s,h+2.,z-3.),(x+8.*s,h+4.,z),
                  (x+17.*s,h+6.,z+12.),(x+24.*s,h+9.,z+22.)]
            emit(path,rand(.31,.55),2,None,True,True,rand(-1.4,.25))


    # Skim across the turn between the loose fringe and the swept crown.
    # Carry each bend through several knots to avoid a striped reflection.
    ridge=[
        [(-16,77,-102),(-4,90,-118),(16,86,-124),(36,72,-119),(54,57,-109),(69,42,-97),(76,25,-85),(72,4,-88),(64,-20,-96),(66,-48,-98)],
        [(-15,87,-98),(2,105,-114),(23,102,-118),(44,87,-111),(65,65,-98),(77,45,-86),(84,23,-70),(81,1,-65),(85,-13,-58),(79,-31,-51)],
        [(-12,97,-82),(5,117,-98),(28,115,-99),(48,98,-94),(69,76,-78),(81,58,-62),(87,39,-43),(87,28,-15),(84,15,8),(79,2,25)]]
    for layer,count,span in [(1,16,(6.,10.)),(2,28,(1.8,4.8)),(2,47,(.38,.71))]:
        for i in range(count):
            t=2.*(i+rand(.1,.9))/count
            k=int(t)
            phase=rand(-pi,pi)
            fall=rand(-15.,13.)
            knots=[]
            for j,(a,b) in enumerate(zip(ridge[k],ridge[k+1])):
                x,y,z=V(a).lerp(V(b),t-k)
                shift=sin(j*pi/9.)*(2.6*cos(phase+j*.73)+layer)
                knots.append((x+shift,y+shift*.8+fall*(j/9.)**3,z-shift*.63))
            emit(knots,rand(*span),layer,'TempleL',span[1]<1.)


    # Two fine broken groups in front of the temples. The outside group
    # stops at the cheekbone and the inner fibres continue to the jaw.
    for s,chain in [(1,'TempleL'),(-1,'TempleR')]:
        for i in range(20):
            k=rand(-1.,1.)
            length=rand(.57,1.) if s>0 else rand(.35,.89)
            path=[(s*31,83,-92),(s*(44+k*6),65,-103),
                  (s*(54+k*5),41,-104),(s*(56+k*5),12,-98),
                  (s*(58+k*7),-31*length,-89+k*8),
                  (s*(56+k*9),-75*length,-84+k*11)]
            emit(path,rand(.32,.75),2,chain,True)


def tail(emit,rng):
    # Each section has a different fall. The inner layer supplies continuity
    # at distance. Two offset shells separate at the shoulder and turn back.
    rand=rng.uniform
    sections=[
        # x y z, lateral radius, depth radius, roll of the section
        (3,16,96,13,13,0.),(3,16,119,12,12,0.),(4,16,136,18,17,.04),
        (5,6,154,26,21,.37),(6,-16,162,32,24,.71),(1,-48,164,34,27,.46),
        (-6,-79,159,35,26,.04),(-9,-110,154,36,23,-.28),
        (-5,-141,163,34,20,.08),(4,-166,170,34,17,.51),
        (9,-193,183,29,12,.87),(2,-218,191,24,9,.6),(-9,-238,202,14,6,.05)]
    for layer,n,w,radius in [(0,42,21,.72),(1,47,11,.97),(2,45,7.1,1.14),(2,76,.66,1.29)]:
        for i in range(n):
            turn=tau*(i+rand(-.43,.43))/n
            volume=radius*rand(.64 if layer==0 else .84,1.05)
            length=rand(.73,1.10)+.037*cos(3*turn)
            curl=rand(.47,1.33)
            seed=rand(0,tau)
            knots=[]
            for j,(x,y,z,rx,rz,a) in enumerate(sections):
                t=j/(len(sections)-1)
                angle=turn+a*curl+.33*sin(t*9+seed)*t
                wave=(4.+radius*8.)*sin(14*t+seed)*t
                dx=rx*cos(angle)*volume
                dr=rz*sin(angle)*volume
                rise=clamp((5.-j)/3.)
                x+=dx+wave+27*t**4*cos(turn+seed)
                y+=rise*dr+min(0.,y)*(length-1.)*t
                z+=(1.-rise)*dr+wave*.76
                knots.append((x,y,z))
            emit(knots,w*rand(.76,1.19),layer,'Back'+('R' if cos(turn)<0 else 'L'),w<1.)


def binding(m):
    """A worn double loop with one brass ferrule, sewn into the outfit mesh."""
    old=m.scale,m.code,m.group
    m.scale=m.hero.head
    m.group='Head'
    m.code=.58
    for dz,col in [(-.004,'66312a'),(.002,'873d2c'),(.006,'552921')]:
        path=[]
        for i in range(33):
            a=i*pi/16
            r=.0169+.00095*sin(a*3.+dz*720)
            path.append((.003+r*cos(a),1.623+r*sin(a),.082+dz+.0021*sin(a+dz*135.)))
        m.seam(path,.00348,col,8,steps=1,axis=(0,0,1))
    m.code=.90
    m.oval((-.0162,1.624,.081),(.0032,.0058,.0068),'a57d44')
    m.scale,m.code,m.group=old
