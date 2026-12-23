shader_type spatial;
render_mode cull_disabled,diffuse_burley;
#include "res://shaders/tree_motion.gdshaderinc"
uniform sampler2D diff : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D alpha : filter_linear_mipmap_anisotropic;
uniform sampler2D nor_gl : hint_normal,filter_linear_mipmap;
uniform sampler2D arm : filter_linear_mipmap;
uniform float extent;
uniform float height;
uniform bool blade;
varying float tip;
varying float threshold;
varying float scatter;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float limit=driving_profile?extent*.68:extent;
	float dist=distance(root,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade=smoothstep(.71*limit,limit,dist);
	threshold=.39+.63*fade;
	tip=clamp(VERTEX.y/max(.01,height),0.,1.);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 breeze=vec2(.77,.38)*sin(dot(root.xz,vec2(.094,.135))+TIME*1.31);
	breeze+=.19*sin(p.xz*8.7+TIME*3.1);
	vec3 wind=vec3(breeze.x,0.,breeze.y)*(blade?.17:.09)*height*tip*tip;
	VERTEX+=transpose(mat3(normalize(MODEL_MATRIX[0].xyz),vec3(0.,1.,0.),normalize(MODEL_MATRIX[2].xyz)))*wind;
	VERTEX.y*=1.-fade*.64;
	if(dist>=limit)VERTEX=vec3(0.);
	scatter=leaf_scatter(p-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
}
void fragment(){
	// Preserve mip gradients across cutout edges. Empty card pixels need
	// only the coverage sample, including in the shadow pass.
	vec2 dx=dFdx(UV),dy=dFdy(UV);
	float coverage=texture(alpha,UV).r;
	if(coverage<threshold)discard;
	vec3 tint=textureGrad(diff,UV,dx,dy).rgb*COLOR.rgb;
	vec2 mask=textureGrad(arm,UV,dx,dy).rg;
	ALPHA=coverage;
	ALPHA_SCISSOR_THRESHOLD=threshold;
	ALBEDO=tint*mix(.53,1.16,tip);
	AO=mask.x*mix(.61,1.,tip);
	NORMAL_MAP=textureGrad(nor_gl,UV,dx,dy).rgb;
	NORMAL_MAP_DEPTH=.79;
	SPECULAR=.23;
	ROUGHNESS=clamp(mask.y,.46,.93);
	BACKLIGHT=tint*vec3(1.14,1.,.63)*(.39+scatter)*tip;
}
