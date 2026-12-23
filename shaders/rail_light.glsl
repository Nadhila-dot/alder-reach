#[compute]
#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform restrict image2D frame;
layout(set=0,binding=1) uniform sampler2D depth_tex;
layout(set=0,binding=2) uniform sampler2D transport;
layout(push_constant,std430) uniform Params {
	vec4 right_near;
	vec4 down_far;
	vec4 forward;
	vec4 eye;
	vec4 sun;
	vec4 sky;
} p;
void main(){
	ivec2 pixel=ivec2(gl_GlobalInvocationID.xy);
	ivec2 size=imageSize(frame);
	if(any(greaterThanEqual(pixel,size)))return;
	float z=texelFetch(depth_tex,pixel,0).r;
	if(z<=0.)return;
	// Forward+ reversed Z. Camera rays are unnormalized at unit view depth.
	float n=p.right_near.w, f=p.down_far.w;
	float d=n*f/(n+z*(f-n));
	vec2 uv=(vec2(pixel)+.5)/vec2(size);
	vec2 ndc=2.*uv-1.;
	vec3 world=p.eye.xyz+d*(p.forward.xyz+ndc.x*p.right_near.xyz+ndc.y*p.down_far.xyz);
	vec2 at=world.xz*p.forward.w;
	if(any(greaterThanEqual(abs(at),vec2(.5))))return;
	vec4 cell=textureLod(transport,at+.5,0.);
	float h=max(world.y-cell.r,0.);
	float strength=(1.-smoothstep(2.,21.,h))*(1.-smoothstep(.46,.5,max(abs(at.x),abs(at.y))));
	float blocked=1.-cell.g;
	float toward=dot(cell.ba,p.sun.xz);
	// First-order diffuse bounce. The input already includes direct light,
	// shadows, live lamps, and sky illumination. Leave sky and alpha intact.
	float bounce=clamp(.12+.5*blocked-.75*toward,0.,1.)*p.sun.w;
	vec3 fill=vec3(1.,.79,.53)*bounce+vec3(.08,.12,.17)*cell.g*p.sky.x;
	vec4 c=imageLoad(frame,pixel);
	vec3 diffuse=min(max(c.rgb,vec3(0.)),vec3(.34));
	c.rgb+=strength*diffuse*(fill-.28*blocked);
	imageStore(frame,pixel,vec4(max(c.rgb,vec3(0.)),c.a));
}
