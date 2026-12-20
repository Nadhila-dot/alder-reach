"""Storm canvas, field denim and equipment. Metres in the shared bind space."""
from math import sin,cos,pi,tau,exp
from mathutils import Vector
from studio import Skin,mix,clamp,spline
from boots import boots

SIDES=((-1,'R'),(1,'L'))
BRASS='ba9056'
HIDE='543328'
EDGE='946440'
WELT='342621'


def dress(hero,source):
    man=hero.male
    m=Skin(hero,'Outfit','Pigment')
    if not man:
        from waves import binding
        binding(m)
    coat='3f4e60' if man else '67684d'
    shell=.42 if man else .1
    seam='6d7486' if man else '8c8356'
    lining='303848' if man else '494932'
    jersey='876540' if man else '584c41'
    trouser='504640' if man else '4e535b'
    cuff='766152' if man else '625e54'

    def stitch(path,colour='b79a70',width=.00084,length=.006):
        # Arc length spacing avoids thick corners and stretched stitches.
        m.tint=colour
        carry=0.
        for a,b in zip(path,path[1:]):
            start=Vector(a)
            delta=Vector(b)-start
            extent=delta.length
            if extent<.0001:continue
            # Thread is narrower than a pixel at gameplay distance. A raised
            # two-sided strip keeps its area when a closed stitch collapses.
            tangent=delta/extent
            outward=Vector((start.x,0.,start.z*2.))
            across=outward.cross(tangent)
            if across.length<.001:across=tangent.orthogonal()
            across.normalize()
            lift=tangent.cross(across)*(.45*width)
            across*=.83*width
            while carry<extent:
                if carry+.001<extent:
                    lo=start+carry*tangent+lift
                    hi=start+min(extent,carry+length*.62)*tangent+lift
                    m.faces.append([m.point(p) for p in (lo-across,hi-across,hi+across,lo+across)])
                carry+=length
            carry-=extent

    def press(x,y,z,size=.008):
        prev=m.code
        m.code=.90
        m.oval((x,y,z),(size,size,.0029),BRASS,12,5)
        m.oval((x,y,z-.003),(size*.48,size*.48,.0014),'5f472c',9,4)
        m.code=prev

    def crumple(x,y,z,a,j):
        f=.004*sin(9*a+19*y)+.003*sin(17*a-9*y)
        return (x+f*sin(a),y+.005*cos(3*a+y*15),z-f*cos(a))

    # All visible cloth panels start on the actual body. The outfit shares
    # a draw surface with the belt, boots and hardware.
    from tailor import waist,sleeve,pants,fitted,on_cloth
    m.code=.42
    jeans=fitted(m,source,False,trouser)
    m.code=shell
    field=fitted(m,source,True,coat)
    m.group=waist

    def patch(tree,rows,tint,lift=.004,back=False,width=11,edge=None):
        """Cut a curved pocket, facing or strap against the cloth."""
        m.tint=tint
        left=[]
        right=[]
        for i,(x,y,w,bias) in enumerate(rows):
            points=[]
            for j in range(width):
                t=2.*j/(width-1)-1.
                v=y+t*bias
                points.append(on_cloth(tree,x+t*w,v,lift+.002*(1.-t*t),back))
            ring=[m.point(p) for p in points]
            if i:
                if back:m.connect(ring,last,False)
                else:m.connect(last,ring,False)
            last=ring
            left.append(points[0])
            right.append(points[-1])
            if not i:bottom=points
        if edge:
            for p in [bottom,left,right,points]:
                m.seam(p,.00155,edge,steps=1)
        return left,right

    def seam_at(tree,points,lift,tint,r=.0017,back=False):
        path=[on_cloth(tree,x,y,lift,back) for x,y in points]
        m.seam(path,r,tint,5,steps=1)
        return path

    def outside(tree,s,y,z,edge,depth=.002):
        hit=tree.ray_cast((s*edge,y,z),(-s,0,0),.21)[0]
        if hit is None:raise ValueError(('Empty seam',s,y,z))
        return hit.x+s*depth,y,z

    # The waistband is narrow through the fly, rising toward the lumbar
    # panel. Use the same weight field as the trousers at every fastening.
    m.code=.42
    m.group=pants
    belt_y=.922 if not man else .903
    def band_point(theta,y,depth):
        # The seat and front rise have radically different radii.
        # Intersect from outside the waist to keep the ends attached.
        u,v=sin(theta),-cos(theta)
        hit=jeans.ray_cast((.32*u,y,.32*v),(-u,0,-v),.31)[0]
        assert hit is not None
        return (hit.x+depth*u,y,hit.z+depth*v)
    m.tint=trouser
    for j in range(8):
        y=belt_y-.013+.006*j
        row=[m.point(band_point(tau*i/84,y,.0038)) for i in range(84)]
        if j:m.connect(prev,row)
        prev=row
    for dy in [-.013,.028]:
        m.seam([band_point(tau*i/84,belt_y+dy,.0047) for i in range(85)],.0014,'373330',4,steps=1)
    for s,_ in SIDES:
        for angle in (.43,1.49,2.53):
            m.tint=trouser
            for j in range(10):
                y=belt_y-.018+.006*j
                row=[m.point(band_point(angle*s+.024*(i-2),y,.005+.004*sin(j*pi/9))) for i in range(5)]
                if j:m.connect(prev,row,False)
                prev=row
            for dy in (-.015,.032):
                stitch([band_point(angle*s+.024*(i-2),belt_y+dy,.007) for i in range(5)],'817261',.00064,.004)
        for back in [False,True]:
            top=spline([(s*.004,.851),(s*.065,.863),(s*.127,.888)],8)
            if not back:top=spline([(s*.085,belt_y-.014),(s*.114,.874),(s*.145,.841)],6)
            stitch(seam_at(jeans,top,.0021,'36332f',.0014,back),'887763',.0006,.005)
    # Baste the curved fly into the front rise. A straight chord across
    # this fold vanishes into the trousers and leaves two dangling threads.
    fly=spline([(.001,.828,.001,0.),(.007,.833,.009,0.),(.012,.845,.014,0.),
                (.012,.872,.014,0.),(.012,belt_y-.012,.014,0.)],5)
    left,right=patch(jeans,fly,trouser,.0024)
    m.seam(left,.00118,'373330',4,steps=1)
    stitch(right,'897761',.00076,.0041)
    press(*on_cloth(jeans,.002,belt_y+.008,.009),size=.006)
    m.code=shell
    m.group=waist
    # Centre placket and contrasting rib insert. The opening follows the sternum.
    end=1.245 if man else 1.31
    bottom=.936 if man else .932
    centre=[(.005*sin(y*12),y,.022 if man else .026,.002) for y in (bottom+(end-bottom)*i/32 for i in range(33))]
    patch(field,centre,coat,.004,edge=lining)
    m.group=waist
    for sign in [-1,1]:
        binding=[on_cloth(field,x+sign*(w-.003),y,.0078) for x,y,w,_ in centre]
        stitch(binding,'927958' if man else 'a08c5f',.00094,.0046)
    if not man:
        m.code=.9
        for x,y,w,_ in centre[3:28:6]:
            press(*on_cloth(field,x-.014,y,.010),size=.0059)
        m.code=shell
    m.code=.58
    inset=spline([(centre[-1][0],end,.006,0),(0,1.365,.049,.002),(.001,1.411,.067,.003),
                  (.004,1.438,.058,.001)],7)
    left,right=patch(field,inset,jersey,.0055)
    for band in [left,right]:
        m.seam(band,.005,lining,6,steps=1)
    m.code=shell
    if man:
        for x,y,w,_ in centre[2::7]:
            press(*on_cloth(field,x,y,.009),size=.0062)
    else:
        line=seam_at(field,[(x,y) for x,y,w,_ in centre],.009,lining,.0045)
        m.code=.9
        stitch(line,'928266',.0019,.0043)
        x,y,z=line[-1]
        m.seam([(x,y,z),(x+.005,y-.011,z-.008),(x+.005,y-.039,z-.012)],
               [.005,.004,.006],'a68153',6,.56)
    for s,side in SIDES:
        m.code=shell
        m.group=waist
        # Pockets with pointed flaps on the work jacket, slanted hip pockets
        # and an unbleached repair thread on the storm jacket.
        x,y,w=(s*.096,1.174,.054) if man else (s*.103,.993,.045)
        bias=s*(.003 if man else .011)
        height=.124 if man else .094
        base=spline([(x,y,w*.58,bias),(x,y+.016,w,bias),(x,y+height,w,bias)],6)
        borders=patch(field,base,'39485a' if man else '5e6045',.006,edge=lining)
        for band in borders:
            stitch([(a,b,c-.0016) for a,b,c in band],seam,.00071,.005)
        flap=spline([(x,y+height-.048,w*.16,bias*.13),(x,y+height-.035,w,bias),
                     (x,y+height+.009,w+.001,bias)],5)
        patch(field,flap,'49596c' if man else '707052',.014,edge=lining)
        # Skive the lower fold back to the pocket so the flap casts a
        # short shadow and stays attached through a torso twist.
        for j,(px,py,w2,tilt) in enumerate(flap[:6]):
            arc=[on_cloth(field,px+t*w2,py+t*tilt,.008) for t in [-1,1]]
            for k,p0 in enumerate(arc):
                high=on_cloth(field,p0[0],p0[1],.014)
                end=[m.point(p0),m.point(high)]
                if j:m.connect(starts[k],end,False)
                elif k==0:starts=[None,None]
                starts[k]=end
        edge=[(x-w*.97,y+height-.03-bias),(x,y+height-.043),(x+w*.97,y+height-.03+bias)]
        stitch([on_cloth(field,a,b,.016) for a,b in spline(edge,8)],seam,.00077,.0047)
        press(*on_cloth(field,x,y+height-.032,.018),size=.006)
        dart=spline([(s*.093,1.04),(s*.1,1.086),(s*.124,1.16),(s*.138,1.24),(s*.133,1.317)],6)
        stitch(seam_at(field,dart[5:] if not man else dart,.001,lining,.0009),seam,.00071,.0052)
        if man:
            line=spline([(s*.103,.992),(s*.145,1.106)],13)
            seam_at(field,line,.003,lining,.006)
            stitch(seam_at(field,[(x+s*.006,y) for x,y in line],.004,coat,.0015),seam)
        back_yoke=spline([(0,1.31),(s*.071,1.32),(s*.119,1.341),(s*.15,1.36)],5)
        seam_at(field,back_yoke,.002,lining,.002,True)
        stitch([on_cloth(field,x,y+.006,.003,True) for x,y in back_yoke],seam)
        if man:
            # The rear yoke traps an inverted pleat at each shoulder.
            # Release it below the scapula instead of a straight ridge.
            line=spline([(s*.105,1.325),(s*.098,1.286),(s*.105,1.231),(s*.115,1.172)],5)
            for k,d in [(0.,.003),(.013,.0016)]:
                path=[on_cloth(field,u+s*k,v,d,True) for u,v in line]
                m.seam(path,[.0025*(1.-j/len(path)) for j in range(len(path))],lining,5,steps=1)
            # Bound hem tab, held by one oxidised stud.
            tab=spline([(s*.109,.944,.041,.004*s),(s*.108,.968,.044,.004*s),
                        (s*.117,.978,.023,.002*s)],4)
            patch(field,tab,'384452',.005,True,edge='273242')
            m.code=.9
            m.oval(on_cloth(field,s*.079,.958,.01,True),(.005,.005,.0025),'9a7f52',10,5)
            m.code=shell
        # Front yoke and chest seam turn into the armhole above the pocket.
        ridge=spline([(s*.029,1.282),(s*.067,1.291),(s*.122,1.306),(s*.171,1.329)],5)
        yoke=[on_cloth(field,x,y,.004) for x,y in ridge]
        m.seam(yoke,.0021,lining,5,steps=1)
        stitch([(x,y+.004,z-.002) for x,y,z in yoke],seam,.00095,.005)
        if not man and s<0:
            # Old pocket opening and little bar tacks.
            opening=spline([(-.136,1.217),(-.099,1.207),(-.054,1.196)],9)
            welt=[on_cloth(field,x,y,.0046) for x,y in opening]
            m.seam(welt,.0059,'45462f',6,.59,steps=1)
            stitch([(x,y+.004,z-.005) for x,y,z in welt],'ad9763',.001,.004)
            for x,y,z in [welt[0],welt[-1]]:
                m.seam([(x,y-.007,z-.004),(x+.001,y+.007,z-.004)],.00183,'735439')
        # Turned lapels. Placing both edges on the surface leaves the long
        # diagonal roll of cloth in relief above it.
        lapel=spline([(s*.081,1.321+s*.008,.005,.0),(s*.071,1.354,.037,.011*s),
                      (s*.08,1.393,.039,s*.008),(s*.061,1.423,.018,s*.002)],5)
        # A separate facing turns under the visible edge. It keeps
        # thickness when the lapel is edge-on to the camera.
        patch(field,lapel,lining,.009,edge=lining)
        edges=patch(field,lapel,coat,.019,edge=lining)
        for i,band in enumerate(edges):
            facing=[on_cloth(field,x,y,.009) for x,y,z in band]
            for j,(a,b) in enumerate(zip(band,facing)):
                pair=[m.point(a),m.point(b)]
                if j:m.connect(old,pair,False)
                old=pair
            stitch([on_cloth(field,a+.003*(1-2*i),b,.021) for a,b,c in band],seam,.0008,.0047)
        # Curved armhole and shoulder yoke. Cut the rear and front
        # separately so the seams always land on the visible panel.
        for back in (False,True):
            armhole=spline([(s*.164,1.259),(s*.176,1.309),(s*.181,1.356),
                            (s*.161,1.385),(s*.126,1.408),(s*.091,1.424)],5)
            m.group=lambda x,h,z: mix('Chest','Arm'+side,clamp((abs(x)-.145)/.056)*clamp((1.415-h)/.102))
            seam_at(field,armhole,.0008,lining,.00165,back)
            stitch([on_cloth(field,x-s*.004,y,.0019,back) for x,y in armhole],seam,.00065,.0052)
        m.group=sleeve
        line=[]
        for j in range(31):
            t=j/30
            y=(1.083 if man else .943)*(1.-t)+1.332*t
            z=.01-.019*(1.-t)**4+.006*sin(4*t)
            line.append(outside(field,s,y,z,.388,.0005))
        m.seam(line,.0015,lining,5,steps=1)
        stitch([(x+s*.001,y,z+.002) for x,y,z in line],seam,.00064,.006)
        if man:
            # Turn-back cuffs. Leave the forearm visible between cuff and watch.
            def roll(x,y,z,a,j):
                x,y,z=crumple(x,y,z,a,j)
                return x,y+.014*sin(a+.41*s)+.008*cos(2*a+15*y)+.008*s,z
            for i in range(3):
                y=1.011+i*.023
                r=.059+i*.0025
                m.loft([(y,r-.006,r,s*.25,.008),(y+.008,r+.004,r+.006,s*.249,.009),
                        (y+.029,r,r+.004,s*.247,.012)],coat if i>0 else lining,28,roll,steps=2)
            if s<0:
                # Align with the actual elliptical wrist in the lowered bind.
                m.group=mix('HandR','ElbowR',.56)
                m.code=.26
                m.loft([(.871,.024,.030,s*.267,-.026),(.895,.025,.031,s*.265,-.021)],WELT,24)
                m.code=.9
                m.oval((s*.291,.883,-.024),(.008,.021,.021),'7c7667',18)
                m.oval((s*.297,.883,-.024),(.004,.018,.018),'2e3134',18)
                m.seam([(s*.301,.89,-.025),(s*.301,.883,-.024),(s*.301,.875,-.035)],.0013,'b7b09d')
            else:
                for j in range(6):
                    start=(.19+j*.007,1.365-.005*j)
                    m.seam([on_cloth(field,*start,.003),on_cloth(field,start[0]+.006,start[1]-.008,.004)],
                           .001,'b59d71',4)
        else:
            m.code=.58
            # Ribbed double cuff. A rolled lip turns up inside the wrist,
            # following the ulna rather than ending on a level cut.
            def rib(x,y,z,a,j):
                bend=.0036*cos(a+.58*s)+.0022*sin(2*a-.77*s)
                raised=.0012*cos(19*a+3*y)+.0016*cos(5*a+s)
                return x+raised*sin(a),y+bend,z-raised*cos(a)
            m.loft([(.869,.027,.032,s*.266,-.022),(.859,.030,.038,s*.266,-.022),
                    (.858,.032,.041,s*.266,-.022),(.863,.034,.042,s*.266,-.022),
                    (.868,.034,.042,s*.265,-.021),(.878,.033,.041,s*.265,-.02),
                    (.901,.038,.046,s*.264,-.017),(.919,.042,.048,s*.263,-.012),
                    (.941,.041,.043,s*.261,-.009)],'494039',60,rib,False,steps=2)
            bound=[rib(s*.266+.034*sin(a),.866,-.022-.042*cos(a),a,0)
                   for a in (tau*k/60 for k in range(61))]
            m.seam(bound,.00165,'342e2c',5,steps=1)
            stitch(bound,'726456',.00069,.0041)
            m.code=shell
            m.loft([(.902,.041,.047,s*.263,-.013),(.911,.045,.05,s*.263,-.013),
                    (.936,.048,.052,s*.262,-.01),(.947,.045,.049,s*.262,-.01)],lining,26,crumple,steps=2)
            for level in (.911,.939):
                line=[crumple(s*.263+.047*sin(a),level,-.012-.052*cos(a),a,0)
                      for a in (tau*k/30 for k in range(31))]
                stitch(line,'89805a',.00068,.0047)
            press(s*.266,.923,-.063,.0056)
            if s>0:
                m.code=.26
                limits=spline([(.244,1.042,.01,.003),(.245,1.062,.026,.002),
                               (.242,1.122,.025,-.002),(.241,1.14,.013,-.001)],4)
                borders=patch(field,limits,'624635',.003,True,edge='886647')
                stitch(borders[0],'b99a6e')
        m.code=.42
        m.group=pants
        x=s*.088
        pocket=spline([(x,.783,.006,.002),(x,.804,.057,s*.009),
                       (x,.896,.059,s*.011)],8)
        patch(jeans,pocket,trouser,.004,True,edge='524e48')
        stitch([on_cloth(jeans,x+.052*t,.877+t*s*.012,.009,True) for t in [i*.2-1 for i in range(11)]],'89735f')
        seam_at(jeans,[(s*(.099+.01*sin(y*7)),y) for y in [.23+.012*i for i in range(46)]],
                 .001,trouser,.0014,True)
        outer=[outside(jeans,s,y,.009+.013*sin(y*9.),.255,.0005)
               for y in [.217+.011*i for i in range(62)]]
        m.seam(outer,.0016,'443e36' if man else '252c32',5,steps=1)
        stitch([(x+s*.0009,y,z+.003) for x,y,z in outer],'8a7359',.00065,.005)
        boots(m,s,side,man,cuff,stitch)

    m.group='Chest'
    m.code=.58
    if man:
        def collar(x,y,z,a,j):
            return x+.001*sin(19*a),y+.008-.013*max(0,cos(a))+.003*sin(a*3),z+.001*cos(27*a)
        m.loft([(1.39,.099,.106,0,-.005),(1.441,.087,.095,0,-.009),
                (1.456,.08,.088,0,-.006),(1.463,.079,.087,0,-.006),
                (1.462,.071,.077,0,-.003),(1.448,.066,.071,0,-.003)],jersey,56,collar,False,steps=2)
        for j in range(56):
            a=tau*j/56
            m.seam([collar(r*sin(a),y,z-d*cos(a),a,j) for y,r,d,z in
                    [(1.431,.090,.098,-.008),(1.441,.087,.095,-.009),(1.456,.08,.088,-.006),
                     (1.463,.079,.087,-.006),(1.462,.071,.077,-.003)]],.0014,'88643f',5)
    else:
        from outerwear import hood,kerchief
        hood(m,field,stitch)
        kerchief(m,stitch)
        m.seam([(.053,1.402,-.093),(.028,1.385,-.14),(.022,1.329,-.174)],
               [.012,.029,.018],'7c3c29',12,steps=4)
        # A rolled overhand knot with the second end returning under it.
        m.seam([(-.019,1.4,-.128),(.002,1.385,-.151),(.029,1.355,-.161),
                (.049,1.338,-.157),(.057,1.35,-.137)],
               [.011,.019,.023,.014,.007],'7e392e',13,.69,4)
        m.group='Scarf'
        for s,_ in SIDES:
            path=spline([(.022,1.332),(.021+.014*s,1.306),(.024+.024*s,1.268),
                         (.026+.029*s,1.196+.036*s)],5)
            ribbon=[(x+.004*sin(j*.42),y,.017-.004*j/len(path)+.002*sin(.57*j),.007*s) for j,(x,y) in enumerate(path)]
            # Lay the panels from the bottom up so occlusion is baked
            # outwards, away from the body, like the jacket fronts.
            tails=patch(field,ribbon[::-1],'813831',.018,edge='733327')
            # Fold each free edge back along the lining instead of a cut plane.
            for band in tails:
                m.seam(band,.0024,'84392a',6,steps=1)
            x,y,w,angle=ribbon[-1]
            for j in range(12):
                t=j/5.5-1.
                a,b,c=on_cloth(field,x+w*t,y+angle*t,.019)
                m.seam([(a,b,c),(a+.001*s,b-.005-.003*sin(j*1.96),c-.001)],.00076,'944839',3,steps=1)
            stitch(tails[1],'c69059',.00085,.009)

    m.code=.26
    if man:
        m.group=lambda x,h,z:mix('Chest','Strap',clamp((1.387-h)/.125)) if h>1.213 else mix('Strap','Hips',(1.213-h)/.215)
        front=spline([(-.148,1.008),(-.081,1.118),(.021,1.266),(.097,1.365),(.121,1.406)],8)
        rear=spline([(-.149,1.007),(-.057,1.174),(.068,1.33),(.121,1.406)],8)
        for line,back in [(front,False),(rear,True)]:
            bands=patch(field,[(x,y,.022,-.009) for x,y in line],HIDE,.022 if not back else .012,back,edge=WELT)
            for band in bands:stitch(band,'9a7152',.00084,.008)
            if back:
                # Folded shoulder pad and its cross-box stitch.
                pad=spline([(.016,1.254,.021,-.011),(.033,1.273,.029,-.013),
                            (.089,1.366,.028,-.012),(.098,1.380,.02,-.009)],6)
                sides=patch(field,pad,'654535',.02,True,edge=WELT)
                for path in sides:stitch([(a,b,c+.002) for a,b,c in path],'b08b68',.00086,.005)
                for k in [-1.,1.]:
                    cross=[on_cloth(field,x+k*width*(i/3.-1.),y+k*bias*(i/3.-1.),.024,True)
                           for i,(x,y,width,bias) in enumerate(pad[3:10])]
                    stitch(cross,'b08b68',.00093,.005)
                m.code=.9
                line=[on_cloth(field,-.068+u,1.154+v,.017,True) for u,v in
                      [(-.03,.004),(.009,-.022),(.025,-.005),(-.017,.024),(-.03,.004)]]
                m.seam(line,.003,'987354',6,steps=2)
                m.code=.26
        m.seam([(-.149,1.008,-.124),(-.178,.978,-.081),(-.192,.951,.011),
                (-.179,.972,.084),(-.148,1.01,.093)],.019,HIDE,8,.28)
        # Carry the two stitched edges around the shoulder with common
        # endpoints on the front and rear bands. Stitch through a folded
        # pad and put a retaining loop behind the buckle.
        bridge=[]
        for k in range(11):
            t=k/5.-1.
            x=.121+t*.022
            bridge.append(spline([
                on_cloth(field,x,1.406-.009*t,.024-.002*t*t),
                (x,1.436-.009*t,-.056),(x,1.446-.009*t,-.014),
                (x,1.437-.009*t,.048),
                on_cloth(field,x,1.406-.009*t,.014-.002*t*t,True)],5))
        for j,path in enumerate(bridge):
            band=[m.point(p) for p in path]
            if j:m.connect(last,band,False)
            if j in (0,10):m.seam(path,.0022,WELT,5,steps=1)
            if j in (1,9):stitch([(x,y+.0016,z) for x,y,z in path],'b48a64',.00089,.005)
            last=band
        m.seam([on_cloth(field,.096+i*.004,1.365-i*.002,.029)
                for i in range(-6,7)],.0064,WELT,8,.6,steps=2)
        for x,y in [(.072,1.333),(-.103,1.083)]:
            m.code=.90
            m.seam([on_cloth(field,x+dx,y+dy,.031) for dx,dy in
                    [(-.028,.005),(.016,-.024),(.026,-.005),(-.016,.024),(-.028,.005)]],.003,BRASS)
            m.code=.26
        # Carry the strap through the gap between the buckle and the
        # satchel's gusset. Both endpoints follow the loaded hip.
        m.seam([on_cloth(field,-.12,1.048,.026),on_cloth(field,-.148,1.008,.027),
                (-.161,.991,-.115),(-.185,.958,-.068)],.022,HIDE,9,.27,steps=4)
    else:
        from outerwear import harness
        harness(m,field,stitch)
    m.group='Bag'
    x,y,z,w=(-.192,.787,.027,.048) if man else (.164,.842,-.091,.046)
    h=.182 if man else .132
    d=.103 if man else .037
    def gusset(px,py,pz,a,j):
        rise=clamp((py-y)/h)
        slack=.0051*sin(a*4+rise*3.7)+.0035*sin(a*8-rise)
        slack+=.0045*sin(8.4*rise+3.*a)*sin(pi*rise)
        slack-=.006*exp(-((rise-.36-.12*cos(a))/.09)**2)
        return px+slack*sin(a),py+.007*sin(3*a+.28)*rise,pz-slack*cos(a)
    m.loft([(y,w*.82,d*.91,x,z),(y+.024,w*.96,d*.99,x,z),(y+h*.48,w,d,x,z),(y+h-.012,w,d,x,z),(y+h,w*.88,d*.95,x,z)],HIDE,32,gusset,power=.58,steps=4)
    m.loft([(y+.59*h,w+.007,d+.006,x,z),(y+h,w+.006,d+.006,x,z),
            (y+h+.012,w*.82,d*.97,x,z)],'6a402b',32,gusset,power=.61,steps=3)
    m.seam([(x,y+.033,z-d-.007),(x,y+h,z-d-.009)],.013,WELT,8,.24)
    press(x,y+.074,z-d-.013)
    # Gussets, a rolled lip and the twin keeper straps on the satchel flap.
    for k in (-1,1):
        seam_x=x+k*w*.95
        outline=[(seam_x,y+.022,z-d*.78),(seam_x,y+.014,z),
                 (seam_x,y+.022,z+d*.78),(seam_x,y+.112,z+d*.83)]
        m.seam(outline,.0026,EDGE)
        if man:
            z0=z+k*.059
            m.seam([(x-.059,y+.034,z0),(x-.061,y+.124,z0),(x-.056,y+.197,z0)],
                   [.01,.013,.011],WELT,7,.26,axis=(0,0,1))
            m.code=.9
            m.seam([(x-.065,y+v,z0+u) for u,v in [(-.016,.082),(.016,.082),
                    (.016,.106),(-.016,.106),(-.016,.082)]],.0027,BRASS,steps=2)
            m.code=.26
    stitch([(x-w*.76,y+.59*h,z-d-.007),(x+w*.76,y+.59*h,z-d-.007)],'b89460')
    hands(hero,source)


def hands(hero,source):
    coords,tris,uv,weights,kinds,_,_=source
    m=Skin(hero,'Hands','Original')
    # The supplied knuckles, tendons and nails share the portrait atlas.
    # Match values in linear light after the skin shader's colour correction.
    m.tint='a6968e' if hero.male else 'f2e7df'
    # Use the donor's own metacarpal positions. Carry the tendon ridges
    # proximally towards the wrist and leave the palm and finger pads soft.
    from studio import pigment
    tint=pigment(m.tint)
    knuckles={side:[Vector(hero.bones[name+'1'+side][0])
                    for name in ('Index','Mid','Ring','Pinky')] for _,side in SIDES}
    def relief(p):
        x,z,h=p
        s=1. if x>0. else -1.
        side='L' if x>0. else 'R'
        wrist=Vector(hero.bones['Hand'+side][0])
        dorsal=clamp((abs(x)-abs(wrist.x)+.004)/.015)
        tendon=joint=0.
        for k in knuckles[side]:
            f=clamp((h-k.z)/max(.01,wrist.z-k.z))
            axis=k.lerp(wrist,.74*f)
            tendon+=exp(-((z-axis.y)/.0037)**2)*sin(pi*f)
            joint+=exp(-((h-k.z)/.009)**2-((z-k.y)/.0065)**2)
        x+=s*dorsal*(.00175*joint+.00142*tendon)
        warmth=clamp(joint+.26*tendon)*dorsal
        if not hero.male:
            # Keep the soft variations along the tendons. Avoid a solid
            # stripe of red across all four knuckles.
            warmth*=.46
            x+=s*dorsal*(.00072*joint+.00039*tendon)
        colour=tuple(a*(1.+b*warmth) for a,b in zip(tint,(.12,-.18,-.194)))
        return (x,z,h),colour
    seen={}
    for tri in tris:
        kind=kinds[tri[0]]
        if kind!='Hands' and not (kind=='Arms' and min(coords[i][1] for i in tri)<(1.077 if hero.male else .913)):continue
        ring=[]
        for i in tri[::-1]:
            key=tuple(round(v,6) for v in coords[i])
            if key not in seen:
                j=m.point(coords[i],extra=(.01,.002),weights=weights[i])
                m.xyz[j],m.colour[j]=relief(m.xyz[j])
                seen[key]=j
            ring.append(seen[key])
        if len(set(ring))==3:
            m.faces.append(ring)
            m.corner_uv.append([(u,1.-v) for u,v in uv[tri[::-1]]])

    if not hero.male:
        # The donor's arm-down conversion lengthens the digits. Fit 181 mm
        # from wrist to middle fingertip, applying the same map to the pivots.
        # Ease into the unchanged sleeve over the uppermost 25 mm.
        def fit_hand(p,side):
            wrist=Vector(hero.bones['Hand'+side][0])
            d=Vector(p)-wrist
            f=clamp(-d.z/.025)
            f=f*f*(3.-2.*f)
            return tuple(wrist+Vector((d.x*(1.-.052*f),d.y*(1.-.055*f),d.z*(1.-.112*f))))
        m.xyz=[fit_hand(p,'L' if p[0]>0 else 'R') for p in m.xyz]
        for name,(p,parent) in list(hero.bones.items()):
            if name[-2].isdigit() and name[:-2] in ('Thumb','Index','Mid','Ring','Pinky'):
                hero.bones[name]=(fit_hand(p,name[-1]),parent)
    nail_beds(hero,m)


def nail_beds(hero,hand):
    """Project short, curved plates onto each distal phalanx in bind space."""
    from mathutils.bvhtree import BVHTree
    from studio import pigment
    detail=next(layer for layer in hero.meshes if layer.name=='Expression')
    scale=detail.scale
    detail.scale=lambda point:point
    tint=pigment('8e6054' if hero.male else 'a9786c')
    for sign,side in SIDES:
        for digit in ('Thumb','Index','Mid','Ring','Pinky'):
            name=digit+'3'+side
            ids={i for i,g in enumerate(hand.weights) if g.get(name,0.)>.35}
            faces=[f for f in hand.faces if all(i in ids for i in f)]
            surface=BVHTree.FromPolygons(hand.xyz,faces)
            joint=Vector(hero.bones[name][0])
            tip=min(hand.xyz[i][2] for i in ids)
            thumb=digit=='Thumb'
            axis=Vector((sign,.52 if thumb else 0.,0.)).normalized()
            width=Vector((-axis.y*sign,axis.x*sign,0.))
            radius=.0046 if thumb else .00335 if digit=='Pinky' else .00428
            reach=.0107 if thumb else .0104
            # Cast along the dorsal normal. The thumb lies obliquely.
            rows=[]
            for j in range(7):
                t=j/6.
                centre=joint.copy()
                centre.z=tip+(.0043 if thumb else .0059)+reach*t
                if thumb:centre.y+=.0045*(1.-t)
                hit=surface.ray_cast(centre+.026*axis,-axis,.047)[0]
                if hit is None:break
                row=[]
                for i in range(7):
                    f=(i-3)/3.
                    p=hit+width*(radius*f*(1.-.29*(2.*t-1.)**4))
                    p.z+=.0017*f*f*(1.-2.*t)
                    contact=surface.ray_cast(p+axis*.012,-axis,.023)[0]
                    if contact is None:break
                    edge=max(abs(f),abs(t*2.-1.))
                    p=contact+axis*(.00057-.00099*edge**3)
                    light=.97+.33*(1.-clamp(t*6.))-.25*edge**3
                    row.append((p,tuple(c*light for c in tint)))
                if len(row)<7:break
                rows.append(row)
            if len(rows)<5:raise ValueError(('Cannot fit nail on distal joint',name))
            for j,row in enumerate(rows):
                ring=[detail.point(tuple(p),weights=name,colour=c) for p,c in row]
                if sign<0:ring.reverse()
                if j:detail.connect(last,ring,False)
                last=ring
    detail.scale=scale
