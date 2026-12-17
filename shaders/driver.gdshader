shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D steel : source_color, filter_linear_mipmap_anisotropic;
varying vec2 radial;

void vertex() {
	radial=VERTEX.yz;
}

void fragment() {
	vec3 iron=texture(steel,UV).rgb;
	// Catch light along the turned edge of the tyre. The hub, spokes and
	// counterweights retain the painted steel and oil from the source mesh.
	float r=length(radial);
	float edge=smoothstep(.558,.58,r)*(1.-smoothstep(.624,.641,r));
	float wear=clamp(dot(iron,vec3(.64,1.2,.36)),0.,1.);
	vec3 rim=vec3(.235,.225,.205)*(.49+.87*wear);
	ALBEDO=mix(iron*1.31,rim+iron*.56,edge);
	METALLIC=.41+.31*edge;
	ROUGHNESS=mix(.66,.32+.11*wear,edge);
}
