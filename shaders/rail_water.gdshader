shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 uv = UV * vec2(2., 1.32) - vec2(0., TIME * 1.29);
	float waves = texture(ripples, uv).r;
	float spray = texture(ripples, uv * 2.3 + vec2(waves * .1, TIME * .16)).g;
	float white = smoothstep(.53, .92, .65 * waves + .35 * spray);
	ALBEDO = mix(vec3(.104, .245, .293), vec3(.855, .93, .945), white);
	ALPHA = clamp(.23 + .55 * waves + .25 * white, .15, .95);
	ROUGHNESS = .19 + .36 * white;
}
