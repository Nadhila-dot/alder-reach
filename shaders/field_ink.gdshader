shader_type canvas_item;
render_mode unshaded;

uniform float shade = 1.0;
uniform bool atlas;
uniform bool inventory;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform sampler2D elevation : filter_linear, repeat_disable;
uniform sampler2D shelter : filter_linear_mipmap, repeat_disable;
uniform sampler2D vellum : filter_linear, repeat_enable;
uniform float field_width;
uniform vec2 paper_size;
uniform vec2 offset;
uniform vec2 focus;
uniform float metres;
varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

// Mirror the unfrayed interior of the paper so its fibres stay on the
// same patch of ground when the chart moves.
float paper(vec2 p) {
	vec2 uv = .06 + .88 * abs(fract(p / 370. + .24) * 2. - 1.);
	return texture(vellum, uv).r - .92;
}

float engraved(float d, float width) {
	return 1. - smoothstep(0., width, abs(d));
}

// Sample the railway-graded heights at two scales. Wide washes describe
// the ridges while the finer shadows pick out individual spurs and gullies.
vec3 terrain(vec2 world, float grain) {
	vec2 uv = world / field_width + .5;
	vec2 dx = vec2(1.15 / field_width, 0.);
	float height = texture(elevation, uv).r;
	vec2 slope = vec2(texture(elevation,uv+dx).r - texture(elevation,uv-dx).r,
		texture(elevation,uv+dx.yx).r - texture(elevation,uv-dx.yx).r) / 2.3;
	vec2 hills = vec2(texture(elevation,uv+dx*5.).r - texture(elevation,uv-dx*5.).r,
		texture(elevation,uv+dx.yx*5.).r - texture(elevation,uv-dx.yx*5.).r) / 11.5;
	float light = dot(normalize(vec3(slope + hills,1.)),vec3(.57,.61,.55));
	vec2 grove = world / 432. + .5;
	float cover = textureLod(shelter,grove,2.).r;
	float needles = textureLod(shelter,grove,0.).r;
	vec3 rock = mix(vec3(.78,.69,.49),vec3(.67,.60,.51),smoothstep(13.,35.,height));
	vec3 pigment = mix(rock,vec3(.19,.29,.24),smoothstep(.03,.79,cover + grain*.62));
	pigment += (cover-needles)*.42;
	float width = clamp(length(slope)*metres*.94,.025,.95);
	float contour = engraved(mod(height+2.,4.)-2.,width);
	float hatch = engraved(fract(dot(world,vec2(.61,.29))+grain)-.5,.27);
	return pigment * max(.28,.53 + light*.7 - contour*.32 - hatch*.13*(1.-light)) + grain;
}

vec3 survey(vec2 p) {
	vec2 world = p * metres + focus;
	float grain = paper(world)*.83 + paper(world*3.14)*.5;
	float d = (texture(shore, world / 512. + .5).r * 255. - 128.) * .25;
	float land = smoothstep(-.65,.65,d / metres);
	float coast = engraved(d,1.15*metres);
	float rings = engraved(mod(d+1.8,3.6)-1.8,.82*metres) * (1. - smoothstep(2.,19.,-d));
	float deep = smoothstep(0.,30.,-d);
	float offshore = smoothstep(145.,255.,length(world));
	vec3 sea = mix(vec3(.27,.46,.47),vec3(.053,.21,.25),deep*.72 + offshore*.28);
	// Small overlapping scallops and very faint survey divisions offshore.
	vec2 wave = world / vec2(7.,3.5);
	wave.x += floor(wave.y)*.5;
	float ripple = engraved(fract(wave.y)-.56+.22*cos(wave.x*6.283),metres*.29);
	vec2 grid = abs(mod(world+25.,50.)-25.);
	sea += grain*.74 + .12*rings + deep*(.029*ripple+.041*engraved(min(grid.x,grid.y),metres));
	vec3 ink = mix(sea,terrain(world,grain),land);
	ink = mix(ink,vec3(1.,.88,.61),coast*.92);
	vec2 edge = abs(p*2./paper_size);
	float vignette = smoothstep(.55,1.4,length(edge));
	float base = smoothstep(.74,1.,p.y*2./paper_size.y);
	float corner = 1.-smoothstep(.0,.63,length((p/paper_size+vec2(.48,.48))*vec2(1.6,2.6)));
	return ink * (1.-.45*vignette) * (1.-.85*base) * (1.-.85*corner);
}

void fragment() {
	if (atlas) {
		COLOR = vec4(survey(UV * paper_size - offset),opacity);
	} else {
		float sides = smoothstep(.08,.34,abs(UV.x-.5));
		float veil = 1. - mix(.38,.20,sides) * shade;
		if (!inventory) {
			float edge = smoothstep(.31,.55,abs(UV.x-.47));
			veil = 1. - mix(.245,.53,edge) * shade;
		}
		COLOR = vec4(0.,0.,0.,COLOR.a * veil);
	}
}
