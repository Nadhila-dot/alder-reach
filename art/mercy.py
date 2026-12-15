"""Blender --background --factory-startup --python art/mercy.py -- [studio.blend]

The ferryman, the counterfeit guest and the last residents of Mercy House.
All dimensions in metres. +Y looks into the face, Z up. Each named mesh has
its origin at the articulation point Godot uses. Vertex paint travels in COLOR_0.
"""
from math import sin, cos, pi, tau, exp, sqrt
from random import Random
from pathlib import Path
import sys
import bpy
from mathutils import Vector as V
from functools import lru_cache

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(216)
rand = rng.uniform
sides = (-1, 1)
bone, ivory, brass, rust = 'c7ac7e','f9e7ba','bf8946','754130'
coal, tar, slate, blood = '09070d','22191b','363940','ac191c'
silk, teal, eye = 'b3a18b','285657','ffcb6c'
parts = {}
verts, faces, pigments, smooth = [], [], [], []
mat = bpy.data.materials.new('Pigmented linen and salt')
mat.use_nodes=True
nodes=mat.node_tree.nodes
paint=nodes.new('ShaderNodeVertexColor')
paint.layer_name='Pigment'
mat.node_tree.links.new(paint.outputs[0],nodes.get('Principled BSDF').inputs[0])

@lru_cache(None)
def rgb(c):
    return tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))

def pt(v,c,k=1):
    verts.append(tuple(v))
    pigments.extend([min(1.,v*k) for v in rgb(c)]+[1.])
    return len(verts)-1

def face(pts,soft=True):
    faces.append(tuple(pts))
    smooth.append(soft)

def commit(name):
    m=bpy.data.meshes.new(name)
    m.from_pydata(verts,[],faces)
    m.polygons.foreach_set('use_smooth',smooth)
    col=m.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
    col.data.foreach_set('color',pigments)
    m.materials.append(mat)
    m.update()
    ob=bpy.data.objects.new(name,m)
    bpy.context.scene.collection.objects.link(ob)
    parts[name]=ob
    verts.clear(); faces.clear(); pigments.clear(); smooth.clear()
    return ob

def join(a,b,reverse=False):
    for j in range(len(a)):
        f=[a[j-1],a[j],b[j],b[j-1]]
        face(f[::-1] if reverse else f)

def tube(points,r,c,n=7):
    last=None
    for i,p in enumerate(points):
        axis=(V(points[min(i+1,len(points)-1)])-V(points[max(0,i-1)])).normalized()
        if not i or abs(axis.dot(u))>.98: u=axis.orthogonal().normalized()
        v=axis.cross(u).normalized()
        u=v.cross(axis)
        rr=r[i] if isinstance(r,(tuple,list)) else r
        row=[pt(V(p)+rr*(u*cos(t*tau/n)+v*sin(t*tau/n)),c,rand(.82,1.07)) for t in range(n)]
        if last: join(last,row)
        else: face(row[::-1])
        last=row
    face(last)

def line(a,b,r,c,n=7):
    tube([a,b],r,c,n)

def orb(p,size,c,n=14):
    x,y,z=p
    w,d,h=size
    last=None
    for j in range(n//2+1):
        a=-1.565+3.13*j/(n//2)
        row=[pt((x+w*cos(a)*cos(t*tau/n),y+d*cos(a)*sin(t*tau/n),z+h*sin(a)),c,.9+.1*sin(a)) for t in range(n)]
        if last: join(last,row)
        last=row

def turn(path,c,fold=0,n=32,pleats=11,rag=False):
    # z, lateral radius, depth, x, y
    last=None
    for i,(z,w,d,x,y) in enumerate(path):
        row=[]
        for j in range(n):
            a=tau*j/n
            f=sin(a*pleats+1.8*z)+.44*sin(a*(pleats+5)-z*3.1)
            q=1+fold*f
            fringe=.129*abs(sin(j*4.11))**5 if rag and not i else 0.
            row.append(pt((x+q*w*cos(a),y+q*d*sin(a),z+fringe),c,
                          rand(.88,1.06)*(1+f*fold*2.2)*(.5 if rag and not i else 1)))
        if last: join(last,row)
        else: face(row[::-1])
        last=row
    face(last)

def oval(x,y,z,w,h,r,c,vertical=False,n=32):
    tube([(x+w*cos(i*tau/n),y+(0 if vertical else h*sin(i*tau/n)),z+(h*sin(i*tau/n) if vertical else 0)) for i in range(n+1)],r,c,6)

def block(p,size,c,angle=0):
    x,y,z=p
    w,d,h=[v/2 for v in size]
    a=len(verts)
    for j in [-h,h]:
        for i,k in [(-w,-d),(w,-d),(w,d),(-w,d)]:
            pt((x+cos(angle)*i-sin(angle)*j,y+k,z+sin(angle)*i+cos(angle)*j),c,rand(.76,1.08))
    for f in [[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]:
        face([a+i for i in f],False)

def bell(x,y,z,q):
    turn([(z+h*q,w*q,w*q,x,y) for h,w in [(-1,.62),(-.94,.64),(-.87,.51),(-.7,.43),(-.24,.36),(-.07,.25),(0,.08)]],brass,n=14)
    orb((x,y,z-q*1.05),(.14*q,)*3,rust,8)
    oval(x,y,z,.13*q,.19*q,.038*q,brass,True,10)

def head(kind):
    # Cheekbones, orbital sockets, nasolabial grooves and a pinched bridge.
    elder=kind=='Mara'
    mask=kind=='Guest'
    skin='d6c7a9' if mask else ('ad9482' if elder else '9f8176')
    hair='302323' if elder else '19151b'
    last=None
    for i in range(41):
        b=(i/40-.5)*3.124
        z=.147*sin(b)
        row=[]
        for j in range(64):
            a=j*tau/64
            x=.108*cos(b)*sin(a)*(1+min(z*1.8,0))
            y=.109*cos(b)*cos(a)-.017+.017*max(0,-sin(b))
            def bump(dx,dz,sx,sz):
                return exp(-((abs(x)-dx)/sx)**2-((z-dz)/sz)**2)
            k=1.
            if cos(a)>0:
                hollow=bump(.044,.014,.029,.022)
                y+=.025*bump(0,-.006,.014,.049)+.017*bump(0,-.025,.018,.012)
                y+=.016*bump(.052,-.018,.032,.019)+.016*bump(.045,.037,.035,.012)
                y+=.018*bump(0,-.058,.04,.017)+.023*bump(0,-.102,.035,.022)
                y-=.012*hollow+.009*bump(.064,-.065,.018,.025)
                k-=.74*hollow+.35*bump(.034,-.024,.02,.044)+.33*bump(0,-.076,.041,.021)
            row.append(pt((x,y,z),skin,k*rand(.85,1.03)))
        if last: join(last,row,True)
        last=row
    for s in sides:
        orb((s*.1,-.014,-.012),(.014,.016,.03),skin)
        orb((s*.014,.108,-.029),(.006,.005,.003),tar)
        orb((s*.045,.084,.012),(.034 if mask else .024,.013,.024 if mask else .009),coal,20)
        if mask:
            orb((s*.043,.098,.012),(.0035,.002,.0038),eye)
            for j in range(4):
                x=s*(.026+.009*j)
                tube([(x,.095,.002),(x+s*.009,.097,-.024),(x+s*.016,.079,-.049-j*.004)],(.003,.002,.0004),tar)
        else:
            for sign in sides:
                tube([(s*(.022+j*.0054),.094-.015*(j/8)**2,.011+sign*.008*sin(j*pi/8)-.003*j/8) for j in range(9)],.0028,skin)
            orb((s*.044,.096,.011),(.004,.002,.003),'b99868',10)
        tube([(s*.014,.104,.034),(s*.043,.102,.044),(s*.075,.081,.039),(s*.088,.058,.027)],[.002,.005,.004,.001],hair)
    if mask:
        orb((0,.088,-.069),(.037,.019,.059),coal,24)
        oval(0,.099,-.069,.037,.058,.0036,'69433b',True,36)
        for j in range(-5,6):
            x=j*.0061
            for s in sides:
                z=-.069+s*.053*sqrt(1-(x/.04)**2)
                line((x,.105,z),(x*.94,.111,z-s*rand(.006,.014)),(.0035,.0018),bone,6)
        for s in sides:
            seam=[(s*(.047+rand(-.007,.005)),.095-.002*(j-3)**2,.104-j*.013) for j in range(6)]
            tube(seam,.0017,tar)
            for x,y,z in seam[1:]:
                line((x-.009,y+.001,z-.005),(x+.008,y,z+.003),.0014,blood)
    else:
        for s in sides:
            tube([(j*.006,.105-.012*(j/5)**2,-.061+s*.003*cos(j*.27)-.006*(j/5)**2) for j in range(-5,6)],.0038,'68413e')
    # Scrimshaw fracture lines follow the curve of the porcelain.
    if mask:
        for side in sides:
            for h in (.123,.094,.069):
                x=.032*side
                points=[]
                for k in range(8):
                    x+=side*rand(.004,.008)
                    z=h-.004*k+rand(-.003,.003)
                    y=.111*sqrt(max(.02,1-(x/.11)**2-(z/.149)**2))-.014
                    points.append((x,y,z))
                tube(points,.0016,'6f5748',5)
            for j in range(17):
                x=side*rand(.07,.102)
                tube([(x,.054,.073),(x*1.21,.073,.01),(x*1.18,.072,-.077),
                      (x*1.27,.094,-rand(.14,.28))], [.004,.003,.002,.0004],hair,5)
    # Loose locks have separate roots, tapered tips and two streaks of salt.
    orb((0,-.058,.032),(.114,.104,.128),hair,26)
    if elder: orb((0,-.15,.036),(.072,.06,.061),hair,18)
    for s in sides:
        for i in range(52 if mask else 33):
            t=rand(-.056,.065)
            drop=rand(.18,.42) if mask else rand(.13,.27)
            lock=[(s*rand(0,.052),t-.021,.14),(s*.069,t+.01,rand(.112,.146)),
                  (s*rand(.096,.124),t,.067),(s*rand(.103,.127),t-.009,-.024),
                  (s*rand(.086,.147),t-.027,-drop*.64),(s*rand(.095,.16),t+.015,-drop)]
            tube(lock,[.009,.012,.009,.007,.005,.0004],hair if i%7 else ('837773' if elder else '463736'),5)
    if not elder:
        turn([(.063,.128,.146,0,-.025),(.076,.132,.15,0,-.025),(.139,.109,.131,0,-.033),
              (.182,.07,.096,.007,-.06),(.19,.015,.023,.017,-.086)],'241f26' if mask else '4c3931',.035,54,21)
        for j in range(3): oval(0,-.022,.053+.009*j,.128,.148,.006,tar if mask else rust)
    commit(kind+'Head')

def coat(kind):
    elder=kind=='Mara'
    shade=teal if elder else '51352b' if kind=='Traveler' else '292531'
    edge='998569' if elder else '815339'
    turn([(-.087,.208,.159,0,0),(-.039,.21,.163,0,0),(.091,.18,.131,0,0),(.216,.166,.117,0,0),
          (.325,.198,.15,0,.009),(.453,.231,.151,0,0),(.504,.215,.125,0,-.012),
          (.551,.115,.102,0,.001),(.592,.074,.079,0,.006)],shade,.045,60)
    turn([(.475,.194,.144,0,0),(.512,.171,.147,0,.006),(.558,.154,.132,0,.001),
          (.584,.138,.13,0,-.01),(.613,.102,.096,0,-.008)],edge,.058,56)
    for k in range(4): oval(0,0,.494+k*.022,.178-.009*k,.15-.004*k,.007,edge)
    for s in sides:
        tube([(s*.152,-.15,.03),(s*.166,-.135,.39),(s*.155,-.091,.516),(s*.165,.05,.514),
              (s*.14,.129,.404),(s*.135,.125,.34),(s*.119,.1,.195),(s*.139,.104,.02)],.024,tar)
        for j in range(4):
            x=s*(.105+.02*j)
            line((x,.133,.385),(x,.14,.414),.002,brass)
        block((s*.109,.121,.127),(.119,.039,.115),shade,.08*s)
        block((s*.109,.148,.167),(.125,.019,.039),edge,.08*s)
        orb((s*.11,.164,.164),(.009,.005,.009),brass,10)
    tube([(0,.162,-.055),(0,.139,.127),(0,.125,.219),(0,.168,.39),(0,.151,.51)],.012,tar)
    for j in range(7):orb((0,.151+.019*cos(.97*j),.015+j*.073),(.009,.009,.01),brass,10)
    if elder:
        tube([(-.097,.128,.52),(0,.184,.394),(.097,.128,.52)],.004,brass)
        oval(0,.186,.37,.016,.027,.004,brass,True)
    commit(kind+'Coat')

def hand(x,y,z,s,stretch):
    # Palm, thumb and four individually curved and jointed digits.
    skin='aa9377'
    orb((x,y,z),(.043,.031,.061),skin)
    for j in range(4):
        u=(j-1.5)*.022
        l=(.095-.014*abs(j-1.5))*stretch
        p=[(x+u,y,z-.028),(x+u*1.2,y+.009,z-.055),(x+u*1.4,y+.016,z-.052-l*.55),
           (x+u*1.52,y+.028,z-.05-l*.84),(x+u*1.51,y+.043,z-.045-l)]
        tube(p,[.013,.012,.009,.008,.005],skin)
        line(p[-2],(p[-1][0],y+.055,p[-1][2]-.008),(.008,.001),tar)
    tube([(x-s*.024,y,z+.019),(x-s*.053,y+.005,z-.009),(x-s*.068,y+.018,z-.046),
          (x-s*.059,y+.039,z-.069)],[.024,.018,.014,.007],skin)

def limbs():
    for i,s in enumerate(sides):
        for key,c in [('Mara',teal),('Traveler','51352b'),('Guest','292531'),('Warden','1d2024')]:
            q=1.48 if key=='Warden' else 1.
            turn([(h*q,w*q,d*q,s*dx,dy*q) for h,w,d,dx,dy in
                  [(-.54,.065,.068,.013,.115),(-.48,.081,.074,.021,.101),(-.395,.081,.08,.027,.068),
                   (-.3,.076,.083,.038,.006),(-.257,.081,.095,.031,-.012),(-.15,.083,.091,.016,.002),
                   (-.049,.095,.1,0,.001),(.02,.084,.086,-.008,0),(.046,.047,.059,-.021,0)]],c,.094,30,8,True)
            for j in range(4):
                oval(s*.014,q*.113,(-.535+j*.012)*q,.079*q,.074*q,.005,blood if j%2 else brass)
            hand(.013*s,.12*q,-.54*q,s,1.8 if key in ('Warden','Guest') else 1.)
            commit(key+'Arm'+str(i))
    turn([(-.415,.078,.083,0,0),(-.26,.086,.091,0,0),(-.08,.102,.109,0,0),(.065,.093,.102,0,0)],slate,.042)
    commit('Trouser')
    turn([(-.44,.071,.086,0,0),(-.32,.068,.08,0,0),(-.19,.082,.084,0,0),(-.09,.085,.085,0,0),(.03,.076,.089,0,0)],tar,.04)
    orb((0,.046,-.412),(.079,.151,.072),tar)
    orb((0,.048,-.458),(.081,.154,.029),coal)
    for i in range(3):oval(0,0,-.107-i*.024,.086,.089,.006,rust)
    for i in range(5):
        line((-.034,.076,-.26-i*.018),(.034,.08,-.267-i*.018),.003,bone)
    commit('Boot')
    turn([(-.018,.166,.093,0,-.187),(.325,.18,.111,0,-.191),(.42,.149,.091,0,-.18)],'615540',.026)
    block((0,-.282,.272),(.269,.043,.198),'45372d')
    for s in sides: block((s*.102,-.31,.255),(.024,.024,.228),tar)
    commit('Pack')
    for j in range(6):
        tube([(-.106,.063,.068-.018*j),(0,.126,.011-.014*j),(.106,.063,.041-.014*j)],.0025,blood)
    commit('Thread')

for k in ['Mara','Guest','Traveler']:
    head(k)
    coat(k)
limbs()

def warden():
    # The drowned ferryman carries the passenger bells in a driftwood crown.
    turn([(.045,.461,.358,0,0),(.34,.433,.324,0,0),(.78,.338,.259,0,0),
          (1.13,.245,.193,0,0),(1.44,.281,.211,0,0),(1.731,.413,.251,0,0),
          (1.839,.305,.239,0,0),(2.014,.103,.106,0,-.034)],'20212b',.087,88,18,True)
    for i in range(58):
        a=tau*i/58
        points=[(w*sin(a+.013*sin(z*6)),d*cos(a),z) for w,d,z in
                [(.144,.115,1.818),(.39,.254,1.729),(.269,.219,1.32),(.269,.218,1.138),
                 (.39,.27,.65),(.467,.354,rand(.05,.47))]]
        tube(points,[.018,.017,.014,.017,.01,.0008],rng.choice(['4a403d','272127','17181d']),5)
    for j in range(8):
        tube([(.36*sin(a/16*pi-.5*pi),.28*sin(a/16*pi),1.805-(.19+j*.039)*sin(a*pi/16)+.009*j) for a in range(17)],
             .006,brass if j in (2,6) else rust,6)
    for i in range(9):
        a=i*pi/8
        bell(.36*cos(a),.285*sin(a),1.814-.403*sin(a),rand(.053,.119))
    commit('WardenMantle')
    orb((0,-.05,.007),(.192,.186,.25),coal,28)
    turn([(-.252,.021,.019,0,.108),(-.144,.091,.067,0,.073),(-.058,.156,.116,0,.032),
          (.064,.179,.119,0,.03),(.152,.141,.101,0,.032),(.202,.03,.024,0,.015)],bone,.021,52)
    for s in sides:
        orb((s*.075,.132,.029),(.069,.028,.06),coal,22)
        orb((s*.067,.161,.025),(.01,.006,.011),eye)
        for j in range(6):
            x=s*(.036+.017*j)
            line((x,.151,-.016),(x*.62,.124,-rand(.076,.206)),(.006,.001),tar)
        tube([(s*.016,.156,.092),(s*.085,.145,.114),(s*.173,.086,.116),
              (s*.216,.019,.193),(s*.223,.026,.271)],[.016,.019,.013,.011,.001],ivory)
        branch=[(.115*s,.009,.104),(.235*s,0,.203),(.28*s,-.063,.324),(.43*s,-.045,.43),
                (.635*s,-.104,.49),(.747*s,-.066,.67)]
        tube(branch,[.068,.048,.031,.023,.012,.0006],rust,10)
        for j in range(1,5):
            x,y,z=branch[j]
            ext=rand(.13,.36)
            tube([(x,y,z),(x-.012*s,y+.012,z+.065),(x+.02*s,y-.021,z+ext*.8),
                  (x-.029*s,y+.024,z+ext)],[.023,.014,.009,.001],tar)
            tube([(x,y,z+.059),(x+s*.063,y+.021,z+.133),(x+s*.091,y+.023,z+.226)],[.009,.005,.0004],bone)
            line((x+.049*s,y,z+.02),(x+.049*s,y,z-.106-j*.032),.0026,blood)
            bell(x+.049*s,y,z-.106-j*.032,.047+j*.004)
        for j in range(23):
            x=s*rand(.129,.2)
            y=rand(-.112,.051)
            tube([(x,y,.112),(x*1.16,y,.01),(x*1.06,y+.026,-.165),(x*1.37,y+.047,-rand(.25,.55))],
                 [.012,.015,.01,.001],tar,5)
    tube([(0,.127,.13),(0,.156,.044),(0,.186,-.039),(0,.197,-.126)],[.021,.025,.014,.002],ivory,11)
    for j in range(8):
        line((-.047+.001*j,.15,-.067-j*.015),(.045-.003*j,.15,-.051-j*.015),.003,blood)
    # River scratches, seed pearls and the iron seal above the brow.
    for i in range(16):
        a=tau*i/16
        orb((.038*cos(a),.145,.128+.035*sin(a)),(.005,)*3,brass,8)
    orb((0,.145,.128),(.022,.01,.022),rust)
    for s in sides:
        for i in range(10):
            a=i*.2
            orb((s*(.072+.07*cos(a)),.141,.026+.065*sin(a)),(.005,)*3,tar,8)
        for i in range(9):
            z=.132-i*.011
            x=s*(.12+i*.005)
            tube([(x,.074,z),(x+.028*s,.029,z-.021),(x+.041*s,-.023,z-.063)],.0035,brass,5)
    commit('WardenHead')

def keepsakes():
    # A chain-hung iron crown over the place setting.
    for h,w in [(0,.48),(.041,.458),(.104,.46),(.212,.322)]:
        oval(0,0,h,w,w,.012,brass,n=48)
    for i in range(12):
        s,c=sin(tau*i/12),cos(tau*i/12)
        tube([(.17*s,.17*c,.42),(.26*s,.26*c,.24),(.46*s,.46*c,.114),(.48*s,.48*c,0),
              (.53*s,.53*c,-.056),(.62*s,.62*c,.014),(.62*s,.62*c,.113)],.012,'554338')
        if i%2==0:
            line((.62*s,.62*c,.11),(.62*s,.62*c,.213),.023,bone,12)
            orb((.62*s,.62*c,.244),(.012,.012,.036),eye)
            tube([(.45*s,.45*c,.125),(.24*s,.24*c,.49),(.094*s,.094*c,.96)],.01,tar)
        else:
            drop=rand(.08,.31)
            line((.48*s,.48*c,0),(.48*s,.48*c,-drop),.004,blood)
            bell(.48*s,.48*c,-drop,.082)
    commit('Chandelier')
    # Hinged portrait frames. Their glass is backed by a face from the cast.
    for d in range(3):
        w=.463-d*.036
        h=.671-d*.042
        for s in sides:
            block((w*s,0,0),(.049,.066,2*h),brass if d==1 else tar)
            block((0,0,s*h),(2*w,.066,.054),brass if d==1 else tar)
    for i in range(48):
        a=i*tau/48
        orb((.354*cos(a),-.075,.504*sin(a)),(.017,.01,.017),brass,8)
    block((0,.026,0),(.81,.033,1.21),coal)
    oval(0,-.069,0,.329,.474,.011,rust,True,48)
    for s in sides:
        for k in sides:
            for j in range(3):
                oval(s*(.316+j*.037),-.056,.462*k,.054,.086,.009,brass,True,16)
    commit('Locket')
    # Rolled film camera with a focusing bellows and a folding viewfinder.
    block((0,0,.175),(.45,.22,.35),tar)
    for s in sides:
        for t in sides: block((.207*s,0,.175+.146*t),(.035,.239,.043),brass)
        block((.2*s,0,.17),(.018,.239,.28),rust)
        orb((.135*s,0,.364),(.048,.048,.021),brass)
    for i in range(8):
        w=.298-.013*i
        block((0,.117+.015*i,.184),(w,.016,w*.89),slate if i%2 else coal)
    for j in range(5):
        line((0,.231+j*.019,.184),(0,.253+j*.019,.184),.092+.013*(j%2),brass if j%2 else tar,32)
    orb((0,.319,.184),(.076,.023,.076),'34606c',24)
    orb((-.028,.342,.2),(.008,.004,.009),ivory,10)
    tube([(-.142,0,.35),(-.097,0,.451),(.102,0,.451),(.142,0,.35)],.014,rust)
    commit('Camera')
    # Brass mounting plate, enameled dial, twin reels, binding and brown tape.
    block((0,0,.057),(.389,.255,.114),tar)
    block((0,0,.117),(.368,.235,.016),rust)
    for i in range(18): block((-.169+.009*i,-.079,.129),(.004,.042,.009),coal)
    for i in range(5): block((.014+i*.031,-.09,.14),(.025,.048,.019),blood if i==0 else bone)
    for s in sides:
        x=.088*s
        for j,w in enumerate([.084,.077,.06,.053,.013]):
            line((x,.029,.121+j*.005),(x,.029,.137+j*.005),w,[coal,brass,tar,slate,ivory][j],26)
        for j in range(5):
            a=tau*j/5
            orb((x+.034*cos(a),.029+.034*sin(a),.153),(.013,.013,.003),coal,10)
    commit('Recorder')
    # A votive cabinet with a crown of tarnished bells.
    for s in sides:
        block((s*.335,0,.75),(.092,.23,2.1),tar)
        block((s*.208,0,1.948),(.602,.421,.074),rust,-s*.79)
        for j in range(3):bell(s*(.055+j*.097),-.132,1.936-j*.086,.086)
    block((0,.051,1.171),(.64,.11,1.12),slate)
    for h in [.62,.712,1.706]:block((0,0,h),(.863,.347,.059),rust)
    oval(0,-.123,1.24,.256,.34,.014,brass,True)
    for i in range(19):
        a=i*tau/19
        line((.206*cos(a),-.135,1.24+.28*sin(a)),(.259*cos(a),-.141,1.24+.34*sin(a)),.007,bone)
    commit('Votive')
    # A wet hand stamped into the walls.
    orb((0,0,0),(.051,.009,.058),'512722')
    for i in range(5):
        x=(i-2)*.021
        line((x,0,.023),(x*1.66,0,.109+.039*cos(1.1*(i-2))),(.011,.006),'56241f')
        line((x,0,-.018),(x,0,-rand(.08,.22)),(.005,.0005),'481e19')
    commit('Print')

def grip():
    # Knuckles are driven independently as each hand closes across the lens.
    turn([(-.68,.071,.068,0,0),(-.36,.069,.062,0,0),(-.09,.057,.05,0,0),
          (-.035,.066,.037,0,0),(.047,.091,.039,0,0),(.103,.086,.037,0,-.006),
          (.13,.078,.027,0,-.003)],'887a68',.021)
    for j in range(6): oval(0,0,-.071-j*.021,.067,.061,.006,blood if j%2 else tar)
    for j in range(4):
        x=(j-1.5)*.04
        tube([(x,.026,.119),(x*.92,.043,.081),(x*.34,.049,-.041),(x*.57,.059,-.147)],
             [.012,.009,.007,.004],'afa388')
    for j in range(6):
        tube([(-.071,.016,.106-j*.004),(-.031,.046,.083-j*.005),(.012,.044,.073-j*.005),
              (.064,.022,.105-j*.005)],.0014,'51372e')
    commit('Palm')
    for j in range(5):
        h=[.185,.208,.197,.16,.142][j]
        tube([(0,0,-.01),(0,0,h*.22),(0,-.007,h*.46),(0,-.02,h*.68),(0,-.048,h*.87),(0,-.071,h)],
             [.018,.016,.017,.014,.013,.009],'ad9c7f',10)
        for z,y,r in [(.46,-.007,.017),(.87,-.048,.013)]:
            orb((0,y,z*h),(r,r,r*1.1),'a38971',10)
        tube([(0,-.035,h*.86),(0,-.057,h),(0,-.098,h+.039),(0,-.142,h+.048)],
             [.012,.011,.007,.0003],tar,8)
        for z in range(3): oval(0,-.007,h*.45+.005*z,.017,.017,.0019,rust,n=12)
        commit('Finger'+str(j))

def instrument():
    # A silver and brass memorial orrery. Independent bells pivot below the
    # carved lintel and the winding hand rides in front of the central dial.
    for h,w,c in [(0,.79,tar),(.041,.824,brass),(.067,.803,rust),(.128,.752,tar),(.157,.773,brass),(.183,.698,slate)]:
        turn([(h,w,w*.42,0,0),(h+.037,w,w*.42,0,0)],c,n=52)
    for s in sides:
        x=.652*s
        for y in [-.108,.085]:
            turn([(.175,.088,.082,x,y),(.26,.08,.077,x,y),(.338,.044,.05,x,y),
                  (.809,.043,.049,x,y),(.892,.074,.074,x,y),(.93,.08,.08,x,y)],rust,.1,27,9)
            for k in range(6): oval(x,y,.247+.024*k+.46*(k>=3),.067,.072,.008,brass,n=15)
        orb((x,0,.998),(.068,.062,.068),brass)
        tube([(x,0,.932),(.458*s,-.01,1.02),(.316*s,-.02,1.207),(.14*s,-.019,1.23),(0,0,1.407)],
             [.055,.046,.041,.024,.005],brass,10)
        for j in range(6):
            a=s*(.184+j*.068)
            oval(a,.018,1.107-.056*j,.06,.119,.009,brass,True,20)
    for r,y,c in [(.374,-.159,tar),(.348,-.106,brass),(.32,-.076,slate),(.26,-.051,tar)]:
        line((0,y-.048,.895),(0,y,.895),r,c,62)
    for i in range(60):
        a=tau*i/60
        r=.277 if i%5 else .248
        line((r*sin(a),-.037,.895+r*cos(a)),(.306*sin(a),-.037,.895+.306*cos(a)),.004 if i%5 else .009,bone)
        if i%5==0:
            orb((.333*sin(a),-.064,.895+.333*cos(a)),(.009,)*3,eye,8)
    for h,w in [(.205, .72),(.826,.72),(.858,.753)]:
        block((0,.146,h),(w*2,.126,.031),brass)
    for x in [-.407,0,.407]:
        for a in range(9):
            t=(a-4)*.36
            orb((x+.11*sin(t),.236,.27+.063*cos(t)),(.009,)*3,bone,8)
        block((x,.205,.773),(.036,.084,.122),rust)
    commit('Mechanism')
    bell(0,0,0,.259)
    for j in range(3):oval(0,0,-.218-.014*j,.143+.012*j,.143+.012*j,.004,tar)
    for j in range(13):
        a=tau*j/13
        line((.102*sin(a),.102*cos(a),-.143),(.116*sin(a),.116*cos(a),-.188),.006,tar)
    commit('Peal')
    tube([(0,0,-.074),(0,0,0),(0,0,.164),(0,0,.292)],[.014,.027,.009,.001],blood)
    orb((0,0,0),(.04,.021,.04),brass)
    oval(0,0,.136,.034,.067,.007,brass,True,21)
    commit('Needle')

warden()
keepsakes()
grip()
instrument()
print('Collection:',len(parts),'parts,',sum(len(o.data.vertices) for o in parts.values()),'vertices')
bpy.ops.export_scene.gltf(filepath=str(root/'assets/mercy/procession.glb'),
    export_format='GLB',export_apply=True,export_vertex_color='ACTIVE',
    export_yup=True,export_animations=False,export_cameras=False,export_lights=False)

# Editable stage, laid out in actual metres. Reuse the limb meshes between subjects.
if '--' in sys.argv:
    out=Path(sys.argv[sys.argv.index('--')+1])
    cast=bpy.data.collections.new('The last crossing')
    bpy.context.scene.collection.children.link(cast)
    for obj in parts.values():
        bpy.context.scene.collection.objects.unlink(obj)
    def place(key,x,y,z,name):
        ob=bpy.data.objects.new(name,parts[key].data)
        ob.location=(x,y,z)
        cast.objects.link(ob)
    for x,key in [(-2.23,'Traveler'),(-.85,'Mara'),(.57,'Guest'),(2.19,'Warden')]:
        tall=key=='Warden'
        place(key+'Head',x,0,2.13 if tall else 1.583,key+' face')
        place(key+('Mantle' if tall else 'Coat'),x,0,0 if tall else .87,key+' coat')
        for i,s in enumerate(sides):
            place(key+'Arm'+str(i),x+(.35 if tall else .234)*s,0,1.78 if tall else 1.365,key+' arm')
            if not tall:
                place('Trouser',x+.107*s,0,.87,key+' thigh')
                place('Boot',x+.107*s,0,.488,key+' boot')
    for i,key in enumerate(['Chandelier','Locket','Camera','Recorder','Votive','Print','Pack','Thread']):
        place(key,-3.8+i*1.09,-3,1.3 if i in [0,1,5,7] else 0,key)
    place('Palm',-4.62,-3,.68,'Palm')
    for i in range(5): place('Finger'+str(i),-4.62+(i-1.5)*.04,-3,.798 if i<4 else .701,'Digit')
    place('Mechanism',.01,-4.3,0,'Nell’s orrery')
    place('Needle',.01,-4.27,.895,'Winding hand')
    for x in [-.407,0,.407]:place('Peal',.01+x,-4.08,.72,'Bell')
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.shading.color_type='VERTEX'
            space.shading.show_cavity=True
            space.region_3d.view_location=(0,0,1.31)
            space.region_3d.view_distance=5.7
            from mathutils import Euler
            space.region_3d.view_rotation=Euler((pi/2,0,pi)).to_quaternion()
            space.region_3d.view_perspective='ORTHO'
    bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
