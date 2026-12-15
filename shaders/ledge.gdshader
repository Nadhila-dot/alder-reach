shader_type spatial;
#include "res://shaders/distance.gdshaderinc"
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D fractures : hint_normal, filter_linear_mipmap;
varying vec3 world;
varying vec3 axis;
varying float fade;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	fade=smoothstep(118.,159.,distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz));
	if(fade>=1.) VERTEX=vec3(0.);
}
void fragment(){
	if(fade>0. && lod_sample(FRAGCOORD.xy)<fade) discard;
	vec3 n=normalize(axis);
	vec3 w=pow(abs(n),vec3(5.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 p=world*vec3(.37,.48,.37);
	vec3 col=texture(stone,p.zy).rgb*w.x+texture(stone,p.xz).rgb*w.y+texture(stone,p.xy).rgb*w.z;
	vec2 a=texture(fractures,p.zy).rg*2.-1.;
	vec2 b=texture(fractures,p.xz).rg*2.-1.;
	vec2 c=texture(fractures,p.xy).rg*2.-1.;
	vec3 bump=vec3(0.,-a.y,a.x)*w.x+vec3(b.x,0.,-b.y)*w.y+vec3(c.x,-c.y,0.)*w.z;
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n+.89*(bump-n*dot(n,bump))));
	float dip=p.y+.057*p.x-.04*p.z+col.g*.09;
	float seam=1.-smoothstep(.0,.056,abs(fract(dip*7.11)-.5));
	float wet=1.-smoothstep(.11,1.46,world.y);
	float layer=1.-.32*seam*(1.-abs(n.y))-.28*wet;
	ALBEDO=mix(col,vec3(dot(col,vec3(.32,.56,.12))),.53)*COLOR.rgb*layer;
	ROUGHNESS=.9-.23*wet;
	SPECULAR=.21;
}
