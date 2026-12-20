"""Returnees' resoled walking boots. Last and pattern dimensions in millimetres."""
from math import sin, cos, pi, tau, exp
from mathutils import Vector
from studio import clamp, mix, spline

# Elevation, half breadth, fore and aft extent, section exponent.
# A broad round toe folds back sharply to the instep. The rear pitches
# forward towards the ankle before flaring out again under the turned cuff.
LAST = [
    (29,59,204,76,.70),(37,60,204,77,.71),(45,61,202,77,.72),
    (53,61,198,76,.73),(64,59,189,74,.75),(71,57,175,72,.77),
    (76,55,152,71,.80),(81,54,132,70,.83),(90,53,114,68,.85),
    (104,52,95,64,.9),(122,52,78,62,.93),(141,51,67,61,.94),
    (153,52,65,62,.94),(163,55,64,63,.94),(179,58,67,64,.92),
    (188,57,64,60,.9),(192,50,58,57,.91)]
SOLE = [(10,61,206,78,.7),(13,64,209,81,.70),(21,65,209,81,.7),
        (25,65,209,81,.7),(27,64,208,80,.7),(30,63,207,79,.7),
        (32,64,208,79,.7),(36,63,207,79,.7),(37,58,201,76,.70)]


def boots(m,s,side,man,cuff,stitch):
    centre=.103*s
    m.code=.58
    m.group='Knee'+side
    def roll(px,h,z,a,j):
        # Remain inside the moving shin at the top, below the collar at
        # the bottom. Narrow the corrugation on the outside of the sock.
        return px+.001*sin(9*a)*sin(a),h+.002*cos(3*a),z-.001*sin(9*a)*cos(a)
    m.loft([(.178,.047,.052,centre,0),(.19,.049,.054,centre,0),
            (.203,.052,.059,centre,0),(.212,.055,.062,centre,0),
            (.218,.051,.056,centre,0),(.226,.044,.052,centre,0)],cuff,30,roll)
    m.group=lambda x,h,z:mix('Foot'+side,'Knee'+side,(h-.104)/.106)
    start=len(m.xyz)
    def point(x,h,z):
        return (centre+.001*(x-s*.069*z),h*.001,z*.001)
    def signed(x,power):
        return x*abs(x)**(power-1) if x else 0.
    def last(row,a,extra=0.,sole=False):
        h,r,f,b,p=row
        z=(b-f-(b+f+2*extra)*signed(cos(a),p))*.5
        toe=clamp((-z-85)/76)
        waist=exp(-((z+26)/54)**2)
        x=(r+extra)*signed(sin(a),p)
        inside=clamp(.5-s*x/76)
        x*=1.-(.095+.105*inside)*waist*clamp((136-h)/76)-.064*clamp((z-5)/38)
        x-=s*6.3*toe**2
        # Slight toe spring and a cut-out beneath the arch. The two
        # contact patches retain the heel and toe pivots used by IK.
        h+=clamp((102-h)/56)*(10*clamp((-z-155)/52)**2+
                              (6.+inside*5.)*waist)
        if not sole:
            flex=exp(-((z+134+.17*s*x)/6)**2)+.74*exp(-((z+117-.12*s*x)/4.8)**2)
            h-=flex*3.3*clamp((h-50)/21)
            ankle=exp(-((h-135+.24*z+s*.10*x)/6.)**2)
            if not man:
                # Two softer compression creases at the instep. Keep every
                # change above the welt and off the heel and toe contacts.
                front=clamp((-z-36.)/36.)
                crease=exp(-((h-112.-.12*s*x+.14*(z+68.))/5.3)**2)
                roll=exp(-((h-99.+.21*s*x-.16*(z+81.))/5.)**2)
                z+=front*(3.4*crease-2.6*roll)
                x*=1.-.045*crease-.027*front*roll
                h-=1.35*exp(-((z+158.-.21*x)/6.)**2)*clamp((h-52.)/15.)
            x*=1.-.043*ankle
            z+=1.8*ankle
        return point(x,h,z)
    def bands(rows,colour,fn,n=40,cap=True,span=(0,tau)):
        m.tint=colour
        for j,r in enumerate(rows):
            arc=[m.point(fn(r,span[0]+(span[1]-span[0])*i/n)) for i in range(n+int(not cap))]
            if j:m.connect(prev,arc,cap)
            elif cap:m.faces.append(arc)
            prev=arc
        if cap:m.faces.append(prev[::-1])
    m.code=.74
    bands(SOLE[:6],'241f1d',lambda r,a:last(r,a,sole=True))
    # Cut transverse channels right through the tread. Narrow the blocks
    # at the tips and stagger the medial and lateral cuts.
    for j,(z,d,w) in enumerate([(65,12,37),(41,13,50),(15,12,48),(-71,12,49),
                                (-97,13,56),(-124,13,57),(-150,12,53),(-174,11,48),(-191,7,33)]):
        for k in (-1,1):
            def tread(px,y,b,a,i):
                return point(1000*px,1000*y,z+1000*b+k*px*93*(-1 if j<3 else 1))
            m.loft([(h*.001,r*w*.001,r*2*d*.001,k*w*.00051,0)
                    for h,r in [(0,.414),(2,.464),(16,.48),(20,.43)]],
                   '282421',10,tread,power=.40)
    def ring(row,extra=0.):
        return [last(row,tau*i/48,extra,True) for i in range(49)]
    m.code=.26
    bands(SOLE[4:],'5b3d2b',lambda r,a:last(r,a,sole=True))
    m.seam(ring(SOLE[4]),.00125,'251d19',4,steps=1)
    stitch(ring(SOLE[6],.6),'c49d6c',.00079,.0063)
    upper='54372c' if man else '654130'
    counter='3b2b26' if man else '4c3125'
    thread='b49673' if man else 'c8a17a'
    rows=spline(LAST,3)
    bands(rows,upper,last)
    # The raised heel counter and toe guard share the sampled upper. End
    # each panel on the same curve used for its binding and needle line.
    for heel in [False,True]:
        mid=pi if heel else 0
        limit=30 if heel else 19
        def span(j):
            t=j/limit
            return 1.97-.68*t**2 if heel else 1.10*(1.-t**4)**.53+.007
        def panel(j,t):
            return last(rows[j],mid+span(j)*t,1.7)
        bands(range(limit+1),counter,panel,22,False,(-1,1))
        edge=[(j,-1) for j in range(limit)]+[(limit,i/11) for i in range(-11,12)]
        edge+=[(j,1) for j in reversed(range(limit))]
        m.seam([panel(j,t) for j,t in edge],.00125,'38241e',5,steps=1)
        stitch([last(rows[j],mid+span(j)*t,2.85) for j,t in edge],thread,.00064,.0048)
    # Hand-cut quarters. The facing comes to rest just underneath each
    # eyelet, continuing downwards into the side of the vamp.
    def quarter(j,k,t,offset=2.):
        front=.26+.089*clamp((j-21)/10)+1.11*clamp((22-j)/9)**1.55
        rear=1.54+.23*clamp((j-20)/16)+.14*sin(.34*j)-.094*k*s
        return last(rows[j],k*(front+t*(rear-front)),offset)
    for k in (-1,1):
        bands(range(13,43),upper,lambda j,t:quarter(j,k,t),12,False,(0,1) if k>0 else (1,0))
        for t in (0,1):
            path=[quarter(j,k,t,2.45) for j in range(13,43)]
            m.seam(path,.00155,'36251d',5,steps=1)
            stitch([quarter(j,k,.048+.9*t,3.1) for j in range(13,43)],thread,.00064,.005)
    # Soft tongue, metal grommets, one continuous knotted lace.
    m.seam([last(r,0.,2.) for r in rows[19:47]],.0205,'34231f',10,.144,steps=1)
    lace='826449' if man else '94775a'
    prev=None
    for j in (22,25,28,31,34,38,41):
        m.code=.9
        eye=[]
        for k in (-1,1):
            c=Vector(quarter(j,k,.082,4.))
            u=(Vector(quarter(j,k,.14))-Vector(quarter(j,k,.04))).normalized()
            v=(Vector(quarter(j+1,k,.082))-Vector(quarter(j-1,k,.082))).normalized()
            axis=u.cross(v).normalized()*k
            eye.append(c+axis*.001)
            m.seam([c+.0041*(u*cos(a)+v*sin(a)) for a in (tau*i/10 for i in range(11))],
                   .00115,'ac8860',4,steps=1)
        m.code=.26
        if prev:
            for i in range(2):
                b=Vector(last(rows[j-2],0,5.8+2*i))
                b.y+=.003 if j<36 else .007
                m.seam([prev[i],b,eye[1-i]],.00225,lace,6,.82,steps=3)
        else:m.seam([eye[0],last(rows[j],0,7.),eye[1]],.00215,lace)
        prev=eye
    knot=Vector(last(rows[42],0.,11.))
    m.seam([prev[0],knot,prev[1]],.0025,lace)
    for k in (-1,1):
        m.seam([knot+.001*Vector((k*u,v,w)) for u,v,w in
                [(0,0,0),(16,9,3),(31,7,6),(23,1,3),(0,0,-3),
                 (15,-9,-4),(28,-20-k*7,4),(27,-36-k*7,8)]],.0021,lace,6,steps=3)
    # A padded ankle with a scooped Achilles and a real return on the lip.
    def collar(row,a):
        h,r,f,b,p=row
        drop=6*max(0.,-cos(a))**3+3*sin(3*a+s)
        return last((h-drop,r,f,b,p),a)
    bands([(170,55,64,65,.92),(174,60,68,68,.92),(180,63,69,70,.92),
           (197,64,71,71,.92),(204,61,70,69,.92),(207,57,65,65,.92),
           (202,51,57,56,.92)],'342823',collar,36,False)
    loop=[point(0,h,z) for h,z in [(106,64),(138,66),(167,72),(211,74),(218,64),(193,54)]]
    m.seam(loop,.01,counter,8,.32,steps=3)
    for k in [-1,1]:stitch([(x+k*.006,h,z+.003) for x,h,z in loop],thread,.00062)
    if not man:
        # Outside heel seams flex and catch grit. Carry a double seam
        # over the flexion line and bury it under the back loop.
        for k in [-1,1]:
            seam=[last(rows[j],pi+k*(1.03-.012*(j-14)),2.65) for j in range(4,29)]
            m.seam(seam,.00162,'422d21',5,steps=1)
            stitch([last(rows[j],pi+k*(1.12-.012*(j-14)),3.2) for j in range(4,29)],
                   thread,.00068,.0048)
        for i in range(start,len(m.xyz)):
            x,v,h=m.xyz[i]
            m.xyz[i]=(centre+(x-centre)*.897,v*.92,h*.977)
            # Rubbed toes and heel counters. Place scuffs in bind space so
            # the leather never swims over the surface as the ankle flexes.
            if m.aux[i][0]!=.26:continue
            rubbed=clamp((v-.14)*16.)*exp(-((h-.063)/.025)**2)
            rubbed+=clamp((-v-.041)*27.)*exp(-((h-.068)/.044)**2)
            patch=.57+.19*cos(x*153+h*65+s)+.23*sin(176*h+v*93)
            scuff=clamp(rubbed*patch)*.54
            m.colour[i]=tuple(c*(1.-scuff)+f*scuff
                              for c,f in zip(m.colour[i],(.32,.171,.087)))
    m.code=.1
