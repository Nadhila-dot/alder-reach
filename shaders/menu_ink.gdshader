shader_type canvas_item;
render_mode unshaded;

uniform sampler2D landscape : source_color, filter_linear, repeat_disable;
uniform sampler2D camp : source_color, filter_linear, repeat_disable;
uniform float aspect;
uniform float dissolve = 0.0;
uniform float shade_end = 0.52;
uniform bool loading = false;
uniform bool eerie = false;

void fragment() {
	vec3 paper = texture(TEXTURE, UV).rgb;
	float grain = paper.r - 0.125;
	float ratio = aspect / (16.0 / 9.0);
	vec2 cover = vec2(min(ratio, 1.0), min(1.0 / ratio, 1.0));
	float drift = sin(TIME * (loading ? 0.32 : 0.15));
	vec2 focus = vec2(loading ? 0.5 : 0.68, 0.47);
	vec2 uv = (UV - focus) * cover + focus;
	vec2 pan = (uv - 0.5) * 0.93 + 0.5 + vec2(drift * 0.032, 0.);
	vec3 paint = texture(landscape, pan).rgb;
	float visibility;
	if (loading) {
		vec2 reverse_pan = (uv - 0.5) * 0.96 + 0.5 + vec2(0.01 - drift * 0.009, 0.);
		paint = mix(paint, texture(camp, reverse_pan).rgb, dissolve);
		visibility = 1.0 - smoothstep(0.68, 0.92, UV.y + grain * 0.22);
	} else {
		visibility = smoothstep(shade_end - 0.34, shade_end, UV.x + grain * 0.24);
		visibility = mix(0.24, 1.0, visibility);
		visibility *= 1.0 - 0.72 * smoothstep(0.74, 1.0, UV.y);
	}
	// Keep the original embossed lettering stationary around all four edges.
	vec2 edge = min(UV, 1.0 - UV) * vec2(aspect, 1.0);
	float rim = smoothstep(0.028, 0.105, min(edge.x, edge.y) + grain * 0.12);
	vec3 ink = paper * vec3(0.55, 0.54, 0.48);
	if (eerie) {
		float value = dot(paint, vec3(.24, .66, .10));
		float mist = smoothstep(.4, .8, UV.y + .06 * sin(12. * UV.x + TIME * .35));
		paint = mix(paint * vec3(.29,.44,.63), vec3(.31,.50,.61) * value, .62);
		paint += vec3(.035,.074,.093) * mist * (1. - dissolve);
		ink *= vec3(.48,.79,.99);
	}
	COLOR = vec4(mix(paper, mix(ink, paint, visibility), rim), COLOR.a);
}
