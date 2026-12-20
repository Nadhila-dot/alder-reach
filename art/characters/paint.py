"""Bake the character's pigment and surface maps in Blender. All distances in mm."""
from pathlib import Path
import numpy as np
import bpy
from math import pi,sin

ASSETS=Path(__file__).resolve().parents[2]/'assets/characters'


def save(name,values,colour=False,alpha=False):
    h,w=values.shape[:2]
    img=bpy.data.images.new(name,width=w,height=h,alpha=alpha)
    img.colorspace_settings.name='sRGB' if colour else 'Non-Color'
    if values.shape[2]==3:
        values=np.dstack((values,np.ones((h,w))))
    if colour:
        values[:,:,:3]=np.maximum(values[:,:,:3],0.)
    img.pixels.foreach_set(values.clip(0.,1.).astype('float32').ravel())
    img.filepath_raw=str(ASSETS/(name+'.png'))
    img.file_format='PNG'
    img.save()
    img.pack()
    img.filepath='//../assets/characters/'+name+'.png'
    return img


def noise(rng,n,w,h):
    # Bilinear value noise on the skin, independent of screen position.
    plane=rng.standard_normal((n+1,n+1))
    y,x=np.mgrid[:h,:w]*n/np.array([h,w])[:,None,None]
    i,j=y.astype(int),x.astype(int)
    u,v=x-j,y-i
    return ((1-u)*plane[i,j]+u*plane[i,j+1])*(1-v)+((1-u)*plane[i+1,j]+u*plane[i+1,j+1])*v


def paint_skin(name,male):
    rng=np.random.default_rng(514 if male else 921)
    n=1024
    y,x=np.mgrid[0:n,0:n]/n
    x=(x-.5)*200
    y=1440+y*320
    a=abs(x)
    grain=rng.standard_normal((n,n))
    broad=noise(rng,19,n,n)
    brush=noise(rng,90,n,n)
    colour=np.zeros((n,n,3))
    colour[:]=[.505,.366,.282] if male else [.783,.566,.456]
    rough=.6+grain*.024
    ao=np.ones_like(x)
    def area(cx,cy,sx,sy):
        return np.exp(-((a-cx)/sx)**2-((y-cy)/sy)**2)
    def dab(c,w):
        colour[:]+=np.array(c)*w[:,:,None]
    # Warm eyelids and malar plane, cool recesses, side of nose and temples.
    dab([-.086,-.075,-.059],(a/84)**2)
    dab([.047,.031,.014],area(19,1653,31,24)+area(35,1602,21,8))
    dab([.023,-.026,-.02],area(41,1592,27,16)+area(0,1584,12,13))
    dab([-.095,-.087,-.069],area(50,1568,17,22)+area(14,1594,5,24))
    dab([-.065,-.068,-.055],area(32,1627,21,11))
    dab([-.09,-.085,-.035],area(33,1612,18,4))
    dab([.06,.055,.048],area(2,1599,5,23)+area(0,1525,19,12))
    dab([-.055,-.06,-.057],area(4,1565,4,7)+area(0,1538,15,3))
    dab([-.035,-.07,-.033],area(1,1552,20,8))
    # Broken, hand-painted colour planes and fine pores.
    patch=np.round((broad*.44+brush*.25)*3)/3
    dab([1,1,1],.022*patch+.013*grain)
    if not male:
        for _ in range(1230):
            u=int(rng.normal(512,209))
            v=int(rng.normal(500,38))
            if not 10<u<n-10 or not 10<v<n-10:continue
            size=rng.uniform(.52,2.26)
            blob=np.exp(-((x[v-7:v+8,u-7:u+8]-x[v,u])**2+(y[v-7:v+8,u-7:u+8]-y[v,u])**2)/(.25*size)**2)
            colour[v-7:v+8,u-7:u+8]-=blob[:,:,None]*rng.uniform(.032,.163)
    else:
        cheek=np.clip((1559+26*(a/66)**1.7+2*broad-y)/9.,0.,1.)
        beard=np.maximum(cheek,np.clip(1.6*area(12,1563,17,6),0,1))
        beard*=(1-area(0,1552,22,10))*np.clip((y-1503)/17,0,1)
        dab([-.101,-.068,-.037],beard)
        stubble=(grain>1.38)*beard
        dab([-.13,-.113,-.104],stubble+.68*np.roll(stubble,1,0))
    # Static detail in the sculpt's rest-space UVs. A noise octave at
    # ~0.5 mm breaks the folds and a broader octave mottles the cheeks.
    pores=noise(rng,338,n,n)
    blood=noise(rng,49,n,n)
    wrinkle=np.zeros_like(x)
    temple=np.clip((a-47.)/28.,0.,1.)
    live=np.clip((y-1480)/32,0,1)*np.clip((1708-y)/35,0,1)
    dab([-.031,-.040,-.029],blood*.29*live)
    dab([.015,-.009,-.011],np.maximum(0,pores*.32+brush*.24)*live)
    dab([-.052,-.042,-.035],temple*live)
    dab([-.11,-.090,-.079],area(1,1503,55,19))
    dab([-.074,-.048,-.028],area(27,1578,7,16))
    dab([.058,.034,.016],area(31,1589,13,12))
    dab([-.073,-.054,-.043],area(22,1554,5,5)+area(0,1569,6,5))
    def fold(u,v,width,weight,power):
        nonlocal wrinkle
        q=(u-v+.14*brush)/width
        furrow=(np.exp(-q*q)-.57*np.exp(-((q-1.8)*.88)**2))*weight
        wrinkle+=furrow*power
        dab([-.065,-.061,-.046],furrow*power)
    # Periorbital rim, tear trough and oblique creases outside each eye.
    arch=np.clip(1.-((a-33.)/17.)**2,0,1)
    slant=1.24*np.sign(x)+.105*(a-33.)
    lid=1622.2+5.8*arch+slant*.47
    bag=1620.2-5.5*arch+slant*.5
    fold(y,lid+3.1,.73,arch**.6,1.28)
    fold(y,bag-2.7,.5,arch,1.02)
    fold(y,1605.6+.016*(a-32)**2,.77,area(27,1607,14,6),.92)
    for i in range(3):
        fold(y,1619+(a-49)*(.19-i*.34)+sin(i+.3)*1.4,.38,area(52,1618,6,7),.78 if male else .47)
    dab([-.145,-.11,-.088],np.exp(-((y-lid)/1.65)**2)*arch)
    dab([-.13,-.13,-.096],np.exp(-((y-bag)/1.26)**2)*arch)
    dab([.03,-.025,-.005],area(19,1620,6,3))
    for i in range(3):
        fold(y,1649+i*5+1.1*np.sin(x*.057+i*.41)+.25*blood,.55,area(9,1654,27,13),.57 if male else .35)
    fold(a,4.5+(y-1637)*.16,.88,area(4,1637,6,6),.91 if male else .47)
    fold(a,15.+(1579-y)*.47-.008*(1568-y)**2,.77,area(22,1565,11,15),.83 if male else .55)
    fold(y,1576.8+.072*(a-8.)**2,1.37,area(9,1577,5.1,3.1),2.1)
    # Delineate the wet edge of the mouth. Pigment falls off at the lip corners.
    lip_y=1553.3+.97*np.sin(a*.26)-1.32*(a/23)**2
    lip_shape=np.clip(1.-(a/23.)**2,0.,1.)
    lip_mask=np.clip((lip_shape*8.-abs(y-lip_y)-.43*brush)/1.8,0.,1.)
    dab([-.046,-.044,-.015] if male else [-.015,-.071,-.045],lip_mask)
    fold(y,lip_y,.67,lip_shape**.5,2.9)
    dab([.041,.019,.016],np.exp(-((y-lip_y+3.)/1.61)**2)*lip_shape)
    wrinkle+=(np.sin(x*6+np.sin((y-1553)*.58))+brush)*lip_mask*.26
    # Pigmented hair beds with individually curved tapered strokes. Bresenham
    # sized subpixel dabs keep a broken leading edge after mip generation.
    hair=np.zeros_like(x)
    def stroke(x0,y0,bend,height,w,strength):
        t=np.linspace(0.,1.,22)
        u=(x0+bend*(.49*t+.51*t*t)+100.)*(n/200.)
        v=(y0+height*(1.64*t-.64*t*t)-1440.)*(n/320.)
        for uu in (-1,0,1):
            for vv in (-1,0,1):
                j=np.int32(u)+uu
                i=np.int32(v)+vv
                pixel=strength*np.maximum(0,1.-((u-j)**2+(v-i)**2)/(w*w*(1.-.84*t)+.43))
                np.maximum.at(hair,(i,j),pixel)
    for s in (-1,1):
        def brow(t):
            return 1635.5+(1.6 if s==1 else -.72)+(.9 if male else 3.1)+4.2*np.sin(2.67*t)+1.3*t-7.1*t**5
        t=(x*s-11)/46.
        width=(4.6 if male else 3.7)*np.clip(1.-.58*t**2,0.,1.)
        bed=np.clip((width-abs(y-brow(t))+.9+brush*.5)/2.8,0.,1.)*np.clip(t*9,0.,1.)*np.clip((1-t)*8,0.,1.)
        if male and s==1:bed*=np.clip(abs(t-.55+.01*(y-1642))*27.-.59,0.,1.)
        hair=np.maximum(hair,bed*.67)
        for _ in range(360 if male else 310):
            k=rng.uniform(.004,.93)
            if s==1 and male and .486<k<.573:continue
            depth=(4.3 if male else 3.55)*(1-.72*k*k)
            r=rng.uniform(-1.1,.32)
            stroke(s*(11+k*46),brow(k)+depth*r,s*rng.uniform(3,7)*(.38+k),
                   (brow(k+.085)-brow(k))+(1-r)*depth*rng.uniform(.38,.85),rng.uniform(.42,1.09),rng.uniform(.52,1.))
    if male:
        for _ in range(3700):
            u=rng.uniform(-68.,68.)
            v=rng.uniform(1516.,1597.)
            if v>1561+35*(abs(u)/64)**1.9+3*sin(u*.23) and (abs(u)>22 or v>1567):continue
            if abs(v-1553)<9 and abs(u)<22:continue
            stroke(u,v,np.sign(u)*rng.uniform(-.18,1.1),-rng.uniform(.55,2.9),rng.uniform(.32,.85),rng.uniform(.16,.73))
        dab([-.073,-.038,-.018],area(8,1563,15,4)+area(0,1529,21,10))
    colour*=1.-hair[:,:,None]*np.array([.88,.91,.89])
    rough+=hair*.11
    ao-=.28*area(33,1625,20,10)+.49*area(8,1575,8,5)+.24*area(20,1552,6,5)
    ao-=.3*area(0,1497,41,22)+.25*area(0,1680,71,21)
    rough-=.135*area(2,1598,16,53)+.17*area(0,1552,23,7)
    height=brush*.21+grain*.115+broad*.28+.29*pores-.68*wrinkle+.28*hair
    # Reserve the leftmost strip for ears, throat and scalp UVs.
    neutral=np.clip((x+94.)/10.,0.,1.)
    tone=[.47,.334,.252] if male else [.745,.527,.415]
    colour=colour*neutral[:,:,None]+(1-neutral[:,:,None])*(np.array(tone)+.013*patch[:,:,None])
    dy,dx=np.gradient(height)
    return [save(name+'_skin',colour,True),
            save(name+'_relief',np.dstack((.5-dx*.39,.5-dy*.39,np.ones_like(x)))),
            save(name+'_surface',np.dstack((ao,rough,np.zeros_like(x))))]


def fibres(name,male):
    """Rasterize sixteen cross sections of the groom. RG tangent, B depth, A coverage.
    Card V gives the root to tip distance so it survives all mip levels."""
    rng=np.random.default_rng(127 if male else 48)
    w,h=192,640
    tiles=np.zeros((h*2,w*8,4))
    for i in range(16):
        tile=tiles[h*(i//8):h*(1+i//8),w*(i%8):w*(1+i%8)]
        tile[:,:,:3]=[.5,1.,.35]
        for _ in range([88,46,24,7][i//4]):
            t=np.linspace(0,1,h)
            x0=rng.uniform(.09,.91)
            drift=rng.uniform(-.095,.095)
            wave=2*pi*(rng.uniform(1.2,1.95) if male else rng.uniform(.48,.94))
            x=.5+(x0-.5)*(.73+.25*np.sin(t*2.87)-.18*t*t)+drift*t
            x+=np.sin(wave*t+rng.random()*6.28)*rng.uniform(.006,.062)
            x+=np.sin(11*t+5*x0)*.014
            x*=w
            tangent=np.gradient(x)*.68
            depth=rng.uniform(.12,.98)
            tip=rng.uniform(.66,1.)
            radius=rng.uniform(.57,1.07)*np.clip((tip-t)*6.,0,1)*np.clip(t*18,0,1)
            for off in range(-2,4):
                ix=np.clip(x.astype(int)+off,0,w-1)
                iy=np.arange(h)
                mask=np.clip(radius+.43-abs(ix-x),0,1)*np.minimum(1,radius*4)
                mask*=np.clip((np.minimum(ix,w-1-ix)-4)/9,0,1)
                norm=1/np.sqrt(tangent*tangent+1)
                tile[iy,ix,0]+=(.5+.5*tangent*norm-tile[iy,ix,0])*mask
                tile[iy,ix,1]+=(.5+.5*norm-tile[iy,ix,1])*mask
                tile[iy,ix,2]+=(depth-tile[iy,ix,2])*mask
                tile[iy,ix,3]+=(1-tile[iy,ix,3])*mask
    return save(name+'_fibres',tiles,alpha=True)

if __name__=='__main__':
    for name in ('finch','rowan'):
        paint_skin(name,name=='rowan')
        fibres(name,name=='rowan')
