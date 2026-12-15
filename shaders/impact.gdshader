shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shaders/fractal.gdshaderinc"
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec2 drift;
void vertex(){
	float size=length(MODEL_MATRIX[0].xyz);
	drift=MODEL_MATRIX[3].xz*.57;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=size;
}
void fragment(){
	float z=textureLod(depth,SCREEN_UV,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 opaque=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float gap=VERTEX.z-opaque.z/opaque.w;
	float cloud=folds(UV*3.5+drift+TIME*vec2(.18,.37));
	float rim=length(UV-.5)+.28*(cloud-.5);
	ALBEDO=vec3(.48,.54,.58)*(.61+cloud);
	ALPHA=COLOR.a*(1.-smoothstep(.08,.46,rim))*smoothstep(0.,.82,gap);
}
