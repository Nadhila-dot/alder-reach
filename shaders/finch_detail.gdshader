shader_type spatial;
render_mode cull_disabled;

// The detail chart stores signed distance below the eye plane in metres.
// Brows and lashes are tapered two-sided ribbons. A grazing light should
// not switch them from bright to jet black as the head turns.
varying float fibre;
varying float enamel;
void fragment() {
	fibre=1.-smoothstep(.012,.021,UV2.y);
	if (!FRONT_FACING) NORMAL=-NORMAL;
	// Only the fine lower lashes lie between the pupil and the cheek.
	float lower=smoothstep(.0005,.004,UV2.y)*fibre;
	// Inside the mouth the lips occlude most direct light. Retain
	// the indirect component and keep the gold studs on their own response.
	enamel=smoothstep(.045,.052,UV2.y)*smoothstep(.05,.19,COLOR.g);
	ALBEDO=COLOR.rgb*(1.+enamel*.19)+lower*vec3(.043,.021,.014);
	float brow=1.-smoothstep(-.009,-.005,UV2.y);
	ALBEDO+=fibre*(1.-lower)*(1.-brow)*vec3(.015,.008,.005);
	ALBEDO*=1.-vec3(.25,.13,.04)*brow;
	ROUGHNESS=mix(.59,.84,fibre);
	SPECULAR=mix(.16,.04,fibre);
}
void light() {
	float facing=dot(NORMAL,LIGHT);
	float lambert=max(facing,0.);
	float strand=.28+.24*abs(facing);
	vec3 energy=LIGHT_COLOR*ATTENUATION/PI;
	DIFFUSE_LIGHT+=energy*mix(lambert*(1.-.82*enamel),strand,fibre);
	float spec=pow(max(dot(NORMAL,normalize(LIGHT+VIEW)),0.),56.);
	SPECULAR_LIGHT+=energy*.086*(1.-.75*enamel)*lambert*spec*(1.-fibre);
}
