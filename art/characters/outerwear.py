"""Cut, double back and bind the hood, storm yoke and neck cloth."""
from math import sin, cos, pi, tau, exp
from studio import mix, clamp, spline, pigment
from tailor import waist, on_cloth


def hood(m,field,stitch):
    # A flattened hood hanging from two front attachment points. Knot rows
    # describe one long centre seam and the two wings from chin to nape.
    # Walk the outer shell down into the hollow, then turn up the lining.
    m.code=.1
    m.group='Chest'
    section=spline([
        # half span, centre height, back depth, pull towards side seam
        (.072,1.426,.054,.035),(.118,1.362,.091,.036),
        (.139,1.233,.104,.025),(.118,1.202,.12,.017),
        (.142,1.225,.15,.038),(.147,1.291,.153,.044),
        (.151,1.338,.165,.049),(.146,1.351,.161,.048),
        (.136,1.342,.145,.042),(.127,1.284,.119,.035),
        (.109,1.266,.1,.027)],4)
    along=[]
    for j,(span,h,depth,pull) in enumerate(section):
        v=j/(len(section)-1)
        row=[]
        path=[]
        for k in range(51):
            u=(k-25)/25
            a=abs(u)
            acc=a**2.26
            # The edge stops at the yoke. Two slack ridges run out of
            # the compressed bottom into opposite corners at the rim.
            y=h+(1.402-h)*acc+.009*sin(4*u+v*5.)*(1-acc)
            x=.89*span*u-.011*(1-acc)*sin(v*pi)
            z=depth*(1-.56*acc)-pull*acc
            if j<7:z-=.016*(1-acc)
            load=sin(v*pi)*(1-acc)
            z+=load*(.012*sin(9*u+6*v)+.007*sin(17*u-12*v))
            z-=.013*exp(-((u-.25+.9*v)/.17)**2)*load
            y+=.022*u*(1-acc)+.008*cos(9*u)*load
            p=(x,y,z)
            tint=pigment('474731' if j>29 else '666747')
            light=.88+.13*cos(u*8+v*14)+.17*exp(-((j-27)/3)**2)
            row.append(m.point(p,colour=tuple(c*light for c in tint)))
            path.append(p)
        if j:m.connect(row,last,False)
        if j==27:
            m.seam(path,.0039,'776c45',6,steps=1)
            stitch([(x,y-.004,z+.0028) for x,y,z in path],'b4a071',.00089,.0056)
        if 11<=j<=28:along.append(path[25])
        last=row
    m.seam(along,.00175,'373927',5,steps=1)
    stitch([(x+.0045,y,z+.0018) for x,y,z in along],'b9a975',.00086,.005)
    # Darts fan out below the belt with one narrow line of topstitch.
    m.group=waist
    for s in [-1,1]:
        dart=spline([(s*.134,.981),(s*.099,1.102),(s*.113,1.218),(s*.14,1.31)],6)
        edge=[on_cloth(field,x,y,.0022,True) for x,y in dart]
        m.seam(edge,.0018,'44442c',4,steps=1)
        stitch([(x-.004*s,y,z+.0014) for x,y,z in edge],'968360',.00072,.006)


def kerchief(m,stitch):
    # A bias-cut scarf makes one turn. The top edge sits low against the
    # nape and crosses over itself at the sternum. The back stays tucked.
    m.code=.58
    m.group='Chest'
    layers=spline([(.067,.084,.0),(.086,.102,.04),(.096,.115,.19),
                   (.088,.106,.33),(.094,.109,.45),(.083,.091,.57),
                   (.089,.1,.7),(.078,.087,.91),(.064,.079,1.),
                   (.052,.059,.89),(.052,.062,.49)],3)
    for j,(w,d,v) in enumerate(layers):
        row=[]
        path=[]
        for i in range(68):
            a=tau*i/68
            front=max(0.,cos(a))
            cross=sin(a+.42*v)
            # The short side must clear the top of the yoke even as the
            # wearer turns. Drop the front close to the knot only at the lip.
            h=1.401+.091*v-(.043+.023*v)*front**4+.012*cross
            h+=.007*sin(3*a+v*4.)+.004*cos(6*a-v*3)
            fold=.005*cos(5*a-v*6.)+.002*cos(9*a+v*3.6)
            p=((w+fold)*sin(a)+.004*v,h,-(d+fold)*cos(a)-.011-.046*front**2)
            path.append(p)
            color=pigment('813e2d' if j<22 else '5d2b26')
            light=(.68+.26*sin(v*17.-1)+.09*sin(4*a+v*6.))
            row.append(m.point(p,colour=tuple(c*light for c in color)))
        if j:m.connect(last,row)
        if j in [7,19]:
            m.seam(path+[path[0]],.00195,'934e34',5,steps=1)
            stitch([(x*1.012,y+.003,z*1.012) for x,y,z in path+[path[0]]],'c08555',.00072,.0044)
        last=row


def harness(m,field,stitch):
    """Finch's satchel hangs across one shoulder. The rear strap goes
    under the hood, the other leg below the kerchief. Distances in m."""
    hide,roll,thread,brass='77513a','493023','c59764','bb9158'
    m.code=.26
    m.group=waist
    # A gently twisted belt. Fit each horizontal strip from the *inside*
    # so the outside of the sleeve is never mistaken for the waist.
    def belt(a,v=0.,lift=0.):
        x,z=sin(a),-cos(a)
        h=1.091-.014*x+.003*sin(3*a)+v*.0185
        # Sample a small arc. A rigid strap spans the minima of the
        # drawstring gathers, with continuous thickness at both edges.
        samples=[]
        for offset in [-.065,0.,.065]:
            direct=(sin(a+offset),0,-cos(a+offset))
            dist=field.ray_cast((0,h,-.027),direct,.187)[3]
            if dist is not None:samples.append(dist)
        d=sum(samples)/len(samples) if samples else .148
        r=d+.0115+.0014*(1.-v*v)+lift
        r+=.011*exp(-((x/.183)**2))*max(0.,-z)**6
        return (r*x,h,r*z-.027)
    steps=88
    # Bound outside edges, turn under on both sides.
    for j,(v,depth) in enumerate([(-.89,-.004),(-1.,-.002),(-.98,0),(-.52,0),
                                  (0.,0.),(.54,0.),(1.,0.),(1.,-.002),(.87,-.004)]):
        row=[]
        m.tint=roll if j in [0,1,7,8] else hide
        for i in range(steps):row.append(m.point(belt(tau*i/steps,v,depth)))
        if j:m.connect(last,row)
        last=row
    for s in [-1,1]:
        stitch([belt(tau*i/steps,.74*s,.00095) for i in range(steps+1)],thread,.00076,.0043)
        m.seam([belt(tau*i/steps,.967*s) for i in range(steps+1)],.00136,roll,5,steps=1)
        # Anchored keepers span the waist, two taller tabs on the back.
        for a in [.50,1.82,2.54]:
            for j in range(9):
                v=j*.37-1.48
                line=[belt(a*s+.038*k,v,.004-.013*clamp((abs(v)-1.)/.48)) for k in [-2,-1,0,1,2]]
                m.tint='605039' if a!=.50 else '5a3928'
                row=[m.point(p) for p in line]
                if j:m.connect(last,row,False)
                if j==4:
                    m.code=.9
                    m.oval(belt(a*s,0.,.005),(.0042,.0042,.0042),brass,10,5)
                    m.code=.26
                last=row
        for i in range(3):
            m.oval(belt((.70+.132*i)*s,0.,.001),(.0029,.0029,.0029),'2f221a',8,5)
    m.code=.90
    buckle=[(-.33,-.72),(-.27,-1.18),(.033,-1.18),(.09,-.8),(.09,.82),
            (.033,1.17),(-.28,1.17),(-.33,.74),(-.33,-.72)]
    m.seam([belt(a,v,.005) for a,v in buckle],.00334,brass,7,steps=3)
    m.seam([belt(a,0.,.006) for a in [-.32,-.21,-.07,.12]],.00235,brass)
    m.code=.26

    # Centre, half-width, slope and lift at the fastening, ribs, shoulder.
    # The leather spans across compressions, unlike a pasted fabric decal.
    front=[(.135,.989,.013,.007,.018),(.105,1.054,.016,.007,.024),
           (.069,1.128,.017,.008,.027),(.031,1.193,.017,.010,.021),
           (-.029,1.263,.017,.012,.024),(-.073,1.328,.019,.011,.028),
           (-.11,1.365,.019,.007,.018),(-.125,1.383,.018,.008,.019)]
    rear=[(.143,1.013,.012,.007,.013),(.116,1.064,.015,.008,.019),
          (.068,1.128,.017,.011,.021),(.011,1.20,.017,.010,.016),
          (-.057,1.286,.018,.009,.013),(-.10,1.346,.019,.009,.014),
          (-.125,1.382,.018,.008,.014)]
    # Keep the ends on the same skin weights as the shell. A small
    # independent swing in the free section lets the strap settle.
    def follow(x,y,z):
        if y<1.034:return mix('Bag','Hips',(y-.994)/.04)
        loads=waist(x,y,z)
        weight=clamp(1.-abs(y-1.225)/.176)*.29
        return {k:w*(1.-weight) for k,w in loads.items()} | {'Strap':weight}
    m.group=follow
    strips=[]
    for back,controls in enumerate([front,rear]):
        grid=[]
        for x,y,w,b,l in spline(controls,6):
            grid.append([on_cloth(field,x+w*t,y+b*t,l+.0016*(1.-t*t),back)
                         for t in [j*.25-1 for j in range(9)]])
        for _ in range(4):
            for j in range(1,len(grid)-1):
                for k,(x,y,z) in enumerate(grid[j]):
                    tangent=.5*(grid[j-1][k][2]+grid[j+1][k][2])
                    grid[j][k]=(x,y,.23*z+.77*(max if back else min)(tangent,z))
        strips.append(grid)
    bridge=[]
    for j in range(9):
        t=j*.25-1
        # Walk the shoulder as an arc around a point inside the sleeve.
        # Top-down rays would miss the near vertical part of the deltoid.
        edge=[]
        x=-.125+t*.018
        for k in range(19):
            a=.57+(pi-1.14)*k/18.
            direction=(0,sin(a),-cos(a))
            d=field.ray_cast((x,1.318,0),direction,.18)[3]
            r=(d if d is not None else .107)+.009+.008*abs(cos(a))**3-.001*t*t
            edge.append((x,1.318+r*sin(a),-r*cos(a)))
        # Ease the curvature where the pad meets the strap, avoiding a
        # ridge above the lapel when the chest turns independently.
        edge=[strips[0][-1][j],*edge,strips[1][-1][j]]
        for _ in range(2):
            edge=[edge[0]]+[tuple(.28*a+.44*b+.28*c for a,b,c in zip(pr,p,nx))
                                for pr,p,nx in zip(edge,edge[1:],edge[2:])]+[edge[-1]]
        bridge.append(edge)
    path=strips[0]+list(zip(*bridge))[1:-1]+strips[1][::-1]
    for j,points in enumerate(path):
        m.tint=hide
        row=[m.point(p) for p in points]
        if j:m.connect(last,row,False)
        last=row
    for k in [0,8]:
        m.seam([row[k] for row in path],.00245,roll,5,steps=1)
        strand=[]
        for row in path:
            x,y,z=row[1 if k==0 else 7]
            strand.append((x,y+.0008,z+.0017*(1 if z>0 else -1)))
        stitch(strand,thread,.00092,.005)

    # Hardware follows the same curves as the raised strap, including the
    # return around the hip. Cut the folded ends obliquely under the buckle.
    for i,j in [(0,15),(1,11),(0,30)]:
        grid=strips[i]
        def top(u,k,rise):
            x,y,z=grid[j+u][k]
            return x,y,z+rise*(1 if i else -1)
        m.code=.9
        route=[(-1,0),(-1,4),(-1,8),(0,8),(1,8),(1,4),(1,0),(0,0),(-1,0)]
        m.seam([top(u,k,.0042) for u,k in route],.00297,brass,7,steps=2)
        if j<25:m.seam([top(0,k,.004) for k in [0,4,8]],.0024,brass,6)
        m.code=.26
        for u in [-3,3]:
            m.seam([top(u,k,.002) for k in range(9)],.0052,'583727',7,.49,steps=1)
        m.code=.9
        m.oval(top(-4,4,.002),(.0044,.0044,.0028),brass,10,6)
    m.code=.26
    m.group='Bag'
    # Round the gusset in two different planes on the front and back.
    for i,controls in enumerate([[(.136,.981,-.138),(.148,.962,-.138),(.16,.946,-.13)],
                                 [(.158,1.001,.059),(.174,.984,.011),(.179,.973,-.036),(.165,.95,-.067)]]):
        route=[strips[i][1][4],strips[i][0][4],*controls]
        m.seam(route,.0165,hide,8,.29,steps=4)
        m.seam([(x+.012,y+.004,z) for x,y,z in route],.0018,roll,5,steps=4)
