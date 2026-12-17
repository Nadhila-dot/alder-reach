shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

// The glow sits on the glass and disappears as the reflector turns away.
void fragment() {
	float axis = max(0., dot(NORMAL, VIEW));
	float radius = length(UV - .5) * 2.;
	float glow = exp(-radius * 4.8) * (1. - smoothstep(.73, 1., radius));
	ALBEDO = vec3(1., .65, .29);
	ALPHA = glow * (1.35 * axis * axis + 1.1 * pow(axis, 12.));
}
