shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform bool driving_profile;
uniform bool short_stem=false;
void vertex(){
	vec2 root = MODEL_MATRIX[3].xz;
	float gust = sin(dot(root,vec2(.63,.31))+TIME*1.82)
		+.37*sin(dot(root,vec2(2.37,1.59))+TIME*2.61);
	VERTEX.xz += vec2(.051,.034)*gust*pow(max(VERTEX.y,0.),2.);
	float d=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float extent=driving_profile ? (short_stem ? 19. : 23.) : (short_stem ? 24. : 42.);
	VERTEX*=1.-smoothstep(.68*extent,extent,d);
}
void fragment(){
	vec3 tissue = COLOR.rgb;
	// Green stalks use a single grey tint in the shared tube buffer.
	if (max(tissue.r,tissue.b)<.15 && abs(tissue.b-tissue.r)<.01)
		tissue *= vec3(.56,1.,.21);
	ALBEDO=tissue;
	BACKLIGHT=tissue*.38;
	ROUGHNESS=.85;
	SPECULAR=.24;
}
