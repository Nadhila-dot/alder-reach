// Original fir sprays. A rib, paired but offset laterals, second-year growth
// and radial needles. Rasterize offline, keeping the surface slopes, light
// and coverage for the forward shader and the distant crown baker.
import { $ } from "bun"
const S=2, w=512*S, h=768*S, W=w*3
const {cos,sin,sqrt,hypot,abs,min,max,round,floor,ceil,PI}=Math
const pixels=new Uint8ClampedArray(W*h*4)
let seed=325721
function r(a:number,b:number){
  seed=(Math.imul(seed,1664525)+1013904223)>>>0
  return a+(b-a)*seed/4294967296
}
for(let slot=0;slot<3;slot++){
  const depth=new Float32Array(w*h).fill(-1000)
  // Tapered strokes in the frontmost layer of each branchlet.
  function stroke(x:number,y:number,z:number,dx:number,dy:number,dz:number,
    width:number,end:number,light:number,nx:number,ny:number,wood=false){
    const count=ceil(hypot(dx,dy)*S*1.28)
    for(let i=0;i<=count;i++){
      const t=i/count, px=(x+t*dx)*S, py=(y+t*dy)*S, pz=z+t*dz
      const rad=max(.62,(width+(end-width)*t)*S), rr=rad*rad
      for(let v=max(6,ceil(py-rad));v<=min(h-7,py+rad);v++){
        for(let u=max(6,ceil(px-rad));u<=min(w-7,px+rad);u++){
          const d=((u-px)**2+(v-py)**2)/rr
          if(d>1)continue
          const at=u+w*v, zSurf=pz+sqrt(1-d)*rad*.45
          if(zSurf<depth[at])continue
          depth[at]=zSurf
          const k=(u+slot*w+W*(h-v-1))*4
          pixels[k]=128+nx*102+23*(u-px)/rad
          pixels[k+1]=128+ny*102+23*(v-py)/rad
          pixels[k+2]=wood ? 19 : max(48,light*(.78+.29*t)*(1-.19*d))
          pixels[k+3]=255
        }
      }
    }
  }
  function brush(x:number,y:number,z:number,az:number,len:number,rise:number,light:number,young:boolean){
    const vx=sin(az),vy=cos(az)
    stroke(x,y,z,vx*len,vy*len,rise,1.75,.42,0,vx,vy,true)
    const phase=r(0,PI*2)
    const count=round(len*r(1.14,1.6))
    for(let i=0;i<count;i++){
      const t=(i+r(.04,.91))/count, a=phase+i*2.4+r(-.32,.32)
      const reach=r(8.5,18)*(1-.22*t)*(young ? .86 : 1)
      const along=r(.28,.79)+t*.31, side=cos(a)*r(.64,1.04)
      const dx=(vx*along+vy*side),dy=(vy*along-vx*side)
      const lift=sin(a), width=r(.71,1.35)
      const tone=light*r(.76,1.15)*(.89+t*.19+lift*.09)
      stroke(x+vx*t*len,y+vy*t*len,z+t*rise,dx*reach,dy*reach,lift*reach,
        width,.28,tone,dx*.69,dy*.72)
    }
  }
  const phase=r(-1,1)*PI
  const rib=(t:number)=>256+sin(t*8+phase)*11*t+sin(t*14)*4
  const light=[164,145,178][slot]
  const pairs=[10,11,9][slot]
  for(let j=0;j<26;j++){
    const t=j/26
    stroke(rib(t),4+t*739,0,rib(t+1/26)-rib(t),739/26,0,5.3-4.4*t,5.3-4.4*(t+1/26),0,.18,.42,true)
  }
  for(let j=0;j<pairs*2;j++){
    const sign=j%2?1:-1
    const t=.064+(j+r(.12,.89))*.813/(pairs*2)
    const start=rib(t), base=4+t*739
    const angle=sign*(r(.73,1.19)-.26*t)
    const length=min((703-base)/cos(angle),(206-abs(start-256))/abs(sin(angle)),
      (1-.72*t**1.58)*r(168,299)*(1+.12*sin(21*t+phase)))
    const bend=sign*r(-.32,.16)
    const rise=r(-52,47)
    const hue=light*r(.69,1.13)*(.92+.18*t)
    const count=max(4,round(length/19))
    let x=start,y=base,z=0
    for(let k=0;k<count;k++){
      const f=(k+1)/count, a=angle+bend*f
      const dx=sin(a)*length/count,dy=cos(a)*length/count
      stroke(x,y,z,dx,dy,rise/count,2.63-f*1.64,2.34-f*1.63,0,sin(a),cos(a),true)
      x+=dx;y+=dy;z+=rise/count
      if(k<1&&j<7)continue
      const turn=k===count-1?0:(k%2?1:-1)*r(.38,.95)
      const shoot=a+turn
      const reach=min(r(32,74)*(1.17-.36*f), (740-y)/max(.1,cos(shoot)),
        (229-abs(x-256))/max(.12,abs(sin(shoot))))
      if(reach>9)brush(x,y,z,shoot,reach,r(-22,32),hue*(.84+.31*f),k===count-1)
    }
  }
  for(let j=0;j<17;j++){
    const f=j/17
    brush(rib(.713+f*.227),529+f*168,r(-10,27),j%2?r(.13,.81):r(-.77,-.04),
      min(55,r(32,66)),r(-14,25),light*r(.9,1.27),true)
  }
}
// Filter over covered needles only. Use the unmodified coverage to construct
// each coarser mip and solve a separate cutout correction for each variant.
let width=W,height=h,input=pixels
const levels:Uint8Array[]=[]
const target=[0,0,0]
while(width>1||height>1){
  const nw=max(1,width>>1), nh=max(1,height>>1)
  const dst=new Uint8ClampedArray(nw*nh*4)
  for(let y=0;y<nh;y++)for(let x=0;x<nw;x++){
    let a=0,b=0,c=0,d=0
    for(let v=0;v<2;v++)for(let u=0;u<2;u++){
      const k=(min(width-1,2*x+u)+width*min(height-1,2*y+v))*4
      const f=input[k+3]
      a+=input[k]*f;b+=input[k+1]*f;c+=input[k+2]*f;d+=f
    }
    const i=(x+y*nw)*4
    dst[i]=d?a/d:128;dst[i+1]=d?b/d:128;dst[i+2]=d?c/d:128;dst[i+3]=d*.25
  }
  const level=new Uint8Array(dst), stride=floor(nw/3)
  if(stride>=2)for(let cell=0;cell<3;cell++){
    const hist=new Int32Array(256)
    for(let y=0;y<nh;y++)for(let x=cell*stride;x<(cell+1)*stride;x++)
      hist[dst[4*(x+y*nw)+3]]++
    if(!levels.length)target[cell]=hist.slice(119).reduce((s,v)=>s+v,0)/(stride*nh)
    let cut=255,covered=0
    for(;cut>0;cut--){covered+=hist[cut];if(covered>=stride*nh*target[cell])break}
    const gain=levels.length?max(.70,min(1.68,119/max(1,cut))):1
    for(let y=0;y<nh;y++)for(let x=cell*stride;x<(cell+1)*stride;x++){
      const k=4*(x+y*nw)+3
      level[k]=min(255,round(dst[k]*gain))
    }
  }
  levels.push(level)
  input=dst;width=nw;height=nh
}
console.log("Needle coverage",target)
await Bun.write(".godot/fir.rgba",new Blob(levels))
const godot=Bun.env.GODOT||"godot"
await $`${godot} --headless --script res://tools/leaf_material.gd -- res://.godot/fir.rgba --fir`
