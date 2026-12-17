shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;

void vertex() {
	// Face camera while preserving each particle's size and world position.
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size,
		INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 flow = UV * .71 + vec2(.02, .12) * TIME;
	float eddy = texture(turbulence, flow).r;
	float billow = texture(turbulence, flow * 2.34 - vec2(TIME * .08, eddy * .21)).r;
	float radius = length(UV - .5) * 2.;
	float fade = 1. - smoothstep(.09, .95, radius + .31 * (eddy - .5));
	ALBEDO = COLOR.rgb * (.55 + .58 * billow);
	ALPHA = COLOR.a * fade * smoothstep(.17, .86, mix(eddy, billow, .48));
}
