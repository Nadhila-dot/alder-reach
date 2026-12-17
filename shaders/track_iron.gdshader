shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grit : repeat_enable, filter_linear;
varying vec3 location;
varying float polished;
void vertex(){
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	polished=smoothstep(-.019,-.003,VERTEX.y)*smoothstep(.01,.75,NORMAL.y);
}
void fragment(){
	vec3 grit_map=texture(grit,(location.xz+location.y*vec2(.41,.78))*.79).rgb;
	float patina=smoothstep(.29,.75,grit_map.r+.17*grit_map.g);
	vec3 rust=mix(vec3(.042,.035,.028),vec3(.19,.081,.037),patina);
	vec3 burnished=vec3(.48,.485,.469)*(.75+.47*grit_map.g);
	ALBEDO=mix(rust,burnished,polished);
	ROUGHNESS=mix(.77,.27,polished);
	METALLIC=mix(.34,.66,polished);
}
