shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/tree_motion.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D vectors : filter_linear_mipmap, repeat_disable;
varying flat vec4 frame;
varying flat float arc;
varying flat vec4 tone;
varying flat vec2 side;

void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz-root;
	float d=length(eye);
	float coverage=COLOR.a>.75 ? 1. : (INSTANCE_CUSTOM.x>=9. ? broad_transition(d) : bough_transition(d));
	vec4 tile=INSTANCE_CUSTOM;
	side=normalize(vec2(eye.z,-eye.x)+vec2(.0001,0.));
	vec3 right=vec3(side.x,0.,side.y);
	float azimuth=atan(-dot(right,MODEL_MATRIX[2].xyz),dot(right,MODEL_MATRIX[0].xyz))*8./TAU;
	float view_index=floor(azimuth);
	arc=azimuth-view_index;
	frame=vec4(mod(view_index,8.),mod(view_index+1.,8.),tile.x,coverage);
	vec3 p=root+right*VERTEX.x*tile.y*length(MODEL_MATRIX[0].xyz);
	p.y+=((1.-UV.y)*tile.z+tile.w)*length(MODEL_MATRIX[1].xyz);
	float seed=fract(dot(root.xz,vec2(.2134,.7748)));
	vec3 dye=mix(vec3(1.09,.88,.83),vec3(.9,1.07,1.07),seed);
	if(tile.x>=9.) dye*=riparian_tint(root);
	tone=vec4(dye*COLOR.rgb,leaf_scatter(-eye));
	if(coverage<=0.)p=root;
	// Also supply a view-space position for fog and the lighting pass.
	VERTEX=transpose(mat3(normalize(MODEL_MATRIX[0].xyz),vec3(0.,1.,0.),normalize(MODEL_MATRIX[2].xyz)))*(p-root)
		/vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
// Blend the two adjacent projections across azimuth boundaries. Use
// explicit gradients within each atlas frame to keep fine boughs stable.
vec2 projection_normal(vec2 st,vec2 dx,vec2 dy){
	vec2 curve=textureGrad(vectors,st,dx,dy).rg;
	// RG8 has no sRGB hardware conversion. Decode the two axes together.
	return curve*(curve*(curve*.305306+.682171)+.012523)*2.-1.;
}
void fragment(){
	float blend=smoothstep(.26,.74,arc);
	vec2 scale=.61/vec2(8.,18.);
	vec2 dx=dFdx(UV)*scale,dy=dFdy(UV)*scale;
	// Resolve coverage before fetching and decoding either normal map.
	float idx=step(.5,blend);
	vec2 tile=clamp(UV,vec2(.004),vec2(.996));
	vec2 st=(vec2(mix(frame.x,frame.y,idx),frame.z)+tile)/vec2(8.,18.);
	vec4 leaf=textureGrad(pigment,st,dx,dy);
	float cut=mix(.405,.34,smoothstep(66.,230.,length(VERTEX)));
	float threshold=mix(1.01,cut,smoothstep(.0,.65,frame.w));
	vec2 n;
	if(blend>0. && blend<1.){
		vec2 other_st=(vec2(mix(frame.y,frame.x,idx),frame.z)+tile)/vec2(8.,18.);
		vec4 other=textureGrad(pigment,other_st,dx,dy);
		float weight=min(blend,1.-blend);
		float alpha=mix(leaf.a,other.a,weight);
		if(alpha<threshold) discard;
		float f=weight*other.a/max(.001,alpha);
		leaf=vec4(mix(leaf.rgb,other.rgb,f),alpha);
		n=mix(projection_normal(st,dx,dy),projection_normal(other_st,dx,dy),f);
	}else{
		if(leaf.a<threshold) discard;
		n=projection_normal(st,dx,dy);
	}
	vec3 forward=vec3(-side.y,0.,side.x);
	vec3 world=vec3(side.x,0.,side.y)*n.x+vec3(0.,n.y,0.)+forward*sqrt(max(.025,1.-dot(n,n)));
	NORMAL=mat3(VIEW_MATRIX)*normalize(world+vec3(0.,.18,0.));
	float crown=smoothstep(.05,.94,1.-UV.y);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=threshold;
	// A neutral trunk should never glow through a backlit crown.
	float blade=smoothstep(-.009,.019,leaf.g-leaf.b)*smoothstep(.015,.069,leaf.g);
	vec3 foliage=leaf.rgb*tone.rgb;
	ALBEDO=foliage*(.54+.55*crown);
	float access=blade*(.26+.74*crown)*(.38+.62*leaf.a);
	EMISSION=foliage*vec3(.58,.395,.114)*access*tone.a;
	AO=.61+.39*crown;
	ROUGHNESS=.91;
	BACKLIGHT=ALBEDO*vec3(1.19,1.05,.51)*access*(.78+tone.a*1.27);
}
