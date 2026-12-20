shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grooves : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec2 offset;
varying vec3 timber;
varying vec3 across;
void vertex(){
	p=VERTEX;
	offset=fract(MODEL_MATRIX[3].xz*vec2(.4127,.8291));
	timber=normalize(MODEL_MATRIX[2].xyz);
	across=normalize(MODEL_MATRIX[0].xyz);
}
void fragment(){
	vec2 uv=vec2((p.x+p.y*.65)*.92,p.z*.497)+offset;
	vec3 wood=texture(oak,uv).rgb;
	float distance_to_seat=abs(abs(p.z)-.523);
	float stain=1.-smoothstep(.084,.246,distance_to_seat+wood.r*.18);
	float grain=dot(wood,vec3(.3,.5,.2));
	float bleach=smoothstep(.13,.88,offset.y)*.38;
	vec3 board=mix(wood*vec3(.97,.79,.69),vec3(grain*1.47),bleach);
	float crack=smoothstep(.92,1.32,abs(p.z))*(1.-smoothstep(.05,.17,grain));
	ALBEDO=board*(.73+.57*offset.x)*(1.-.47*stain-.59*crack)*mix(.34,1.,smoothstep(-.04,.057,p.y));
	ROUGHNESS=.87-.18*stain;
	AO=.99-.36*stain;
	vec2 bump=texture(grooves,uv).rg*2.-1.;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(across*bump.x-timber*bump.y)*.54);
}
