// Offline twig material bake. Run from the project with bun tools/cottonwood.ts.
// Each cell carries an independent depth field. Bake the exposed surface, the
// shelter from surrounding leaves and the light lost through overlapping blades.
import { $ } from "bun"
const S=512, W=S*3, H=S*2
const colour=new Uint8ClampedArray(W*H*4)
const mask=new Uint8ClampedArray(W*H*4)
let seed=431941
function r(a:number,b:number){
  seed=(Math.imul(seed,1664525)+1013904223)>>>0
  return a+(b-a)*(seed/4294967296)
}
const {sin,cos,abs,min,max,pow,PI}=Math
const clamp=(x:number)=>max(0,min(1,x))

for(let cell=0;cell<6;cell++){
  const offset=cell%3*S+Math.floor(cell/3)*S*W
  const z=new Float32Array(S*S).fill(-1000)
  const layers=new Uint8Array(S*S), id=new Uint16Array(S*S)
  let serial=0
  function sample(x:number,y:number,depth:number,nx:number,ny:number,luma:number,thin:number,age:number){
    x=Math.floor(x);y=Math.floor(y)
    if(x<3||y<3||x>=S-3||y>=S-3)return
    const k=x+y*S,i=4*(offset+x+W*y)
    if(serial!==id[k]){id[k]=serial;layers[k]++}
    if(depth<z[k])return
    z[k]=depth
    colour[i]=127+nx*127
    colour[i+1]=127+ny*127
    colour[i+2]=luma
    colour[i+3]=255
    mask[i+1]=255*thin
    mask[i+2]=255*age
    mask[i+3]=255
  }
  function leaf(x:number,y:number,depth:number,az:number,length:number){
    serial++
    const dx=sin(az),dy=-cos(az),yaw=r(-1.18,1.18),pitch=r(-.96,1.)
    const tip=r(-.29,.31),arc=r(-.23,.27),age=r(.08,.96),hue=r(148,224)
    const span=length*r(.28,.42),heart=r(.43,.8)
    const flaw=r(.14,.94),nibble=r(-.17,.08)
    for(let v=0;v<length;v+=.48){
      const t=v/length
      const width=span*pow(sin(t*PI),heart)*(1.45-.95*t)
      const half=width*cos(yaw)
      for(let side=-1;side<=1;side+=2){
        const edge=1+.037*sin(78*t+side*1.25)+.033*sin(136*t)
          -max(0,nibble-1.7*abs(t-flaw))*(side<0?2:0)
        for(let j=0;j<half*edge;j+=.48){
          const u=j/half,across=j*side+arc*v*t
          const rib=t*8.5-u*(1.21-t*.39)-u*u*.31+.23*side+.061*sin(12*t)
          const vein=abs(rib-Math.round(rib))
          const pale=clamp(1-u*28)*.24+clamp(1-vein*24)*(.18-.12*u)
          const lift=pow(u,1.5)*(.29+.134*sin(2*PI*rib))
          const ax=yaw+side*lift,ay=pitch+2*t*tip
          const h=depth+v*(sin(pitch)+tip*t)+side*j*Math.tan(yaw)-lift*j*.37
          const l=(.83+.112*t+.079*u+pale+r(-.044,.044))*hue
          sample(x+dx*v-dy*across,y+dy*v+dx*across,h,
            .74*(dx*sin(ay)-dy*sin(ax)),.74*(dy*sin(ay)+dx*sin(ax)),l,
            .65+.195*u+.104*t-1.37*pale,age)
        }
      }
    }
  }
  function twig(x:number,y:number,depth:number,angle:number,length:number,level:number){
    serial++
    const turn=r(-.33,.32),slope=r(-.48,.5)
    const X=(t:number)=>x+length*t*sin(angle+turn*t)
    const Y=(t:number)=>y-length*t*cos(angle+turn*t)
    const Z=(t:number)=>depth+length*t*slope
    for(let i=0;i<length;i+=.48){
      const t=i/length,w=(.84+level*1.24)*(1-.73*t)
      for(let k=-w;k<=w;k+=.68){
        sample(X(t)+k,Y(t),Z(t),0,0,37,.0,.2)
        sample(X(t),Y(t)+k,Z(t),0,0,37,.0,.2)
      }
    }
    const count=level===2?8:level===1?(cell>2?2:3):5
    const spin=r(0,1)>.5?1:-1
    for(let j=0;j<count;j++){
      const t=.058+.914*(j+r(.26,1.04))/count
      const a=angle+turn*t*1.7+spin*(j%2?1:-1)*r(.58,1.39)*(1-.48*t)
      if(level){
        const ratio=level===2?r(.36,.56):r(.38,.67)
        twig(X(t),Y(t),Z(t),a,length*ratio*(1.13-.59*t),level-1)
      }else leaf(X(t),Y(t),Z(t),a+r(-.63,.74),r(23,54))
    }
    if(!level) leaf(X(1),Y(1),Z(1),angle+turn*2,r(27,45))
  }
  if(cell===5)leaf(260,502,0,0,491)
  else twig(256,506,0,r(-.12,.12),r(361,418),2)
  let filled=0
  for(let y=0;y<S;y++)for(let x=0;x<S;x++){
    const k=x+y*S,i=4*(offset+x+W*y)
    if(!layers[k])continue
    filled++
    let cover=0
    for(let q=0;q<16;q++){
      const d=3+q*2.4,ix=Math.round(x+d*cos(q*2.4)),iy=Math.round(y+d*sin(q*2.4))
      if(ix<0||ix>=S||iy<0||iy>=S)continue
      cover+=clamp((z[ix+iy*S]-z[k])/d-.22)
    }
    mask[i]=255*(1-.73*cover/16)
    mask[i+1]*=pow(.71,layers[k]-1)
  }
  console.log('Twig',cell,'coverage',(100*filled/(S*S)).toFixed(1)+'%')
}
await $`magick -size ${W+'x'+H} -depth 8 rgba:- assets/flora/cottonwood.png < ${colour}`

// Average lighting only over covered pixels. Solve the alpha threshold
// separately for each twig and mip to keep distant leaf density stable.
const levels:Uint8Array[]=[]
const target=new Float32Array(6)
let w=W,h=H,input=mask
for(let k=0;k<6;k++){
  let hit=0
  for(let y=0;y<S;y++)for(let x=0;x<S;x++)
    if(input[4*(x+k%3*S+(y+Math.floor(k/3)*S)*W)+3])hit++
  target[k]=hit/(S*S)
}
while(w>1||h>1){
  const nw=max(1,w>>1),nh=max(1,h>>1),size=Math.floor(nw/3)
  const dst=new Uint8ClampedArray(nw*nh*4)
  for(let y=0;y<nh;y++)for(let x=0;x<nw;x++){
    const i=(x+y*nw)*4
    let a=0,b=0,c=0,d=0
    for(let dy=0;dy<2;dy++)for(let dx=0;dx<2;dx++){
      const j=(min(w-1,2*x+dx)+min(h-1,2*y+dy)*w)*4
      const f=input[j+3]
      a+=input[j]*f;b+=input[j+1]*f;c+=input[j+2]*f;d+=f
    }
    dst[i]=a/max(1,d);dst[i+1]=b/max(1,d);dst[i+2]=c/max(1,d);dst[i+3]=d*.25
  }
  const result=new Uint8Array(dst)
  if(size>=1)for(let cell=0;cell<6;cell++){
    const hist=new Int32Array(256),base=(cell%3+Math.floor(cell/3)*nw)*size
    for(let y=0;y<size;y++)for(let x=0;x<size;x++)hist[dst[4*(base+x+y*nw)+3]]++
    let cutoff=255,total=0
    for(;cutoff>0;--cutoff){
      total+=hist[cutoff]
      if(total>=target[cell]*size*size)break
    }
    const gain=max(.85,min(2.3,128/max(1,cutoff)))
    for(let y=0;y<size;y++)for(let x=0;x<size;x++){
      const j=4*(base+x+y*nw)+3
      result[j]=min(255,Math.round(dst[j]*gain))
    }
  }
  levels.push(result)
  input=dst;w=nw;h=nh
}
const raw='res://.godot/leaf_light.rgba'
await Bun.write('.godot/leaf_light.rgba',new Blob(levels))
const godot=Bun.env.GODOT||'godot'
await $`${godot} --headless --script res://tools/leaf_material.gd -- ${raw}`
