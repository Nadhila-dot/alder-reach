shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/tree_motion.gdshaderinc"
uniform sampler2D leaves : filter_linear_mipmap,repeat_disable;
uniform sampler2D light_map : filter_linear_mipmap,repeat_disable;
varying float thin;
varying vec3 up;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float d=distance(root,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float outer=driving_profile?67.:86.;
	float fade=1.-smoothstep(.71*outer,outer,d);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float tip=clamp(VERTEX.y,0.,1.);
	vec2 wind=vec2(.008,.004)*sin(dot(p.xz,vec2(.094,.135))+TIME*1.31);
	VERTEX.xz+=wind*tip*tip;
	VERTEX*=fade;
	thin=tip;
	up=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec4 lighting=texture(light_map,UV,-.23);
	vec2 dx=dFdx(UV)*exp2(-.24),dy=dFdy(UV)*exp2(-.24);
	if(lighting.a<.421)discard;
	vec3 shape=textureGrad(leaves,UV,dx,dy).rgb;
	ALPHA=lighting.a;
	ALPHA_SCISSOR_THRESHOLD=.421;
	vec3 n=normalize(up+vec3(shape.x-.5,.04,shape.y-.5)*1.19);
	NORMAL=mat3(VIEW_MATRIX)*n;
	float light=lighting.r*(.47+.53*thin);
	vec3 skin=COLOR.rgb*shape.b*(.24+.94*shape.b)*mix(.53,1.23,light);
	ALBEDO=mix(vec3(.061,.034,.013),skin,smoothstep(.13,.25,shape.b));
	AO=.59+.41*light;
	ROUGHNESS=.81;
	BACKLIGHT=skin*vec3(1.25,1.09,.59)*lighting.g;
}
