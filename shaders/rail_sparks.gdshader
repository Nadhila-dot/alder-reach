shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float clock;
uniform float strength;
uniform float travel;
varying float energy;
float hash(float seed){
	return fract(sin(seed*123.41)*483.93);
}
void vertex(){
	// Each quad is a short streak following a ballistic path in chassis space.
	float id=UV2.x;
	float side=sign(VERTEX.x);
	float lifetime=.15+.28*hash(id+3.);
	float age=fract(clock/lifetime+hash(id));
	float t=max(0.,age*lifetime-UV.x*(.014+.038*hash(id+8.)));
	vec3 v=vec3(side*(1.25+3.*hash(id+1.)),1.4+4.2*hash(id+4.),travel*(4.+8.*hash(id+5.)));
	VERTEX+=v*t-vec3(0.,10.5*t*t,0.);
	vec3 eye=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz;
	vec3 width=normalize(cross(v-vec3(0.,21.*t,0.),eye-VERTEX));
	VERTEX+=width*(UV.y-.5)*(.041+.044*hash(id+9.));
	energy=(1.-age)*step(hash(id+11.),strength)*smoothstep(-.045,.014,VERTEX.y);
}
void fragment(){
	ALBEDO=mix(vec3(5.6,.56,.006),vec3(10.,4.03,.44),energy*energy);
	ALPHA=energy*(1.-UV.x*.83)*(1.-abs(2.*UV.y-1.));
}
