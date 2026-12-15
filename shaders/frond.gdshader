shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
#include "res://shaders/tree_motion.gdshaderinc"
uniform sampler2D blade : source_color,filter_linear_mipmap_anisotropic;
varying float tip;
varying float light;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float d=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float range_m=driving_profile ? 17. : 27.;
	tip=clamp(VERTEX.y*2.,0.,1.);
	float gust=sin(dot(p.xz,vec2(.094,.135))+TIME*1.31);
	float flutter=sin(p.x*5.8+p.z*7.5+TIME*3.23);
	VERTEX.y+=(.015*gust+.007*flutter)*tip*tip;
	VERTEX*=1.-smoothstep(range_m*.72,range_m,d);
	light=leaf_scatter(p-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
}
void fragment(){
	float rib=1.-smoothstep(.006,.066,abs(UV.x-.5));
	vec3 skin=texture(blade,vec2(.248+(UV.x-.5)*.205,.74-.48*UV.y)).rgb;
	vec3 body=COLOR.rgb*(.53+skin.g*1.87+.23*rib);
	ALBEDO=UV.x<0.?COLOR.rgb*.61:body;
	NORMAL*=sign(dot(NORMAL,VIEW));
	AO=.46+.54*tip;
	ROUGHNESS=.57+.23*skin.g;
	SPECULAR=.23;
	BACKLIGHT=body*vec3(1.43,1.16,.66)*(.71+1.31*light);
}
