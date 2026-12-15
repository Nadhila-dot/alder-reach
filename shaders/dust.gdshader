shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shaders/fractal.gdshaderinc"
global uniform vec4 daylight;
varying vec2 phase;
varying float lit;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	float size=length(MODEL_MATRIX[0].xyz);
	phase=center.xz*.54;
	lit=daylight.w*pow(max(0.,dot(normalize(center-CAMERA_POSITION_WORLD),daylight.xyz)),2.);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(center,1.));
	VERTEX*=size*vec3(1.75,1.25,1.);
}
void fragment(){
	float distance_to_edge=length(UV-.5);
	float cloud=folds(phase+UV*3.2+vec2(TIME*.33,TIME*.26));
	float alpha=smoothstep(.19,.72,cloud)*(1.-smoothstep(.028,.498,distance_to_edge));
	ALBEDO=mix(vec3(.195,.117,.068),vec3(.86,.518,.218),lit)*(.75+cloud*.4);
	ALPHA=alpha*COLOR.a*smoothstep(1.,3.,length(VERTEX));
}
