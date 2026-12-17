shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

global uniform vec4 daylight;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D eddies : filter_linear, repeat_enable;
uniform float ambient = 1.;
varying vec4 cloud;
varying vec3 sun;
varying vec2 seed;

void vertex() {
	float diameter = length(MODEL_MATRIX[0].xyz);
	vec3 centre = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	float angle = INSTANCE_CUSTOM.y;
	mat2 spin = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
	MODELVIEW_MATRIX = mat4(1.);
	VERTEX = centre + vec3(spin * VERTEX.xy * diameter, 0.);
	sun = mat3(VIEW_MATRIX) * daylight.xyz;
	sun.xy = transpose(spin) * sun.xy;
	cloud = INSTANCE_CUSTOM;
	cloud.z *= smoothstep(.35, .9 + diameter*.46, -centre.z);
	seed = vec2(mod(cloud.x,4.),floor(cloud.x*.25));
}

void fragment() {
	vec2 uv = UV;
	vec2 flow = UV*.39+seed*.24+vec2(.036,.048)*TIME;
	vec2 swirl = vec2(texture(eddies,flow).r,texture(eddies,flow.yx-.41).r)-.5;
	uv += swirl * vec2(.067,.06);
	vec3 volume = texture(atlas, (seed+clamp(uv,.016,.984))*.25).rgb;
	vec2 slope = volume.gb*2.-1.;
	vec3 normal = normalize(vec3(slope,sqrt(max(.02,1.-dot(slope,slope)))));
	float light = .5+.5*dot(normal,sun);
	float rim = (1.-volume.r)*(.4+.6*light);
	vec3 ash = mix(vec3(.52,.537,.55), vec3(.024,.021,.019),sqrt(cloud.w));
	ash *= .38+.53*light*light*daylight.w+.17*(1.-volume.r);
	ash += vec3(1.,.88,.68)*daylight.w*(.067*rim+.054*pow(light,5.));
	ALBEDO = ash * ambient;
	ALPHA = cloud.z * volume.r;
}
