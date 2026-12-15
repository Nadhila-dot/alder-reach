shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D leaf : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grooves : hint_normal, filter_linear_mipmap, repeat_disable;
varying float fade;
void vertex(){
	float d=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	fade=smoothstep(5.,11.,d);
	if (d>=11.) VERTEX=vec3(0.);
}
void fragment(){
	if (UV.x>1.5) {
		vec2 p=vec2(UV.x-2.5,UV.y);
		float v=p.y;
		float x=abs(p.x);
		// Heart-shaped base, paired lobes and a slender pendant tip.
		float broad=pow(max(.0,sin(PI*pow(v,.56))),.83)*(.48-.23*v);
		float edge=broad+.046*sin(14.*v+.7)*sin(PI*v)-x;
		edge=min(edge,v-.115*exp(-x*15.));
		if(edge<fade*.45) discard;
		vec2 uv=vec2(.248+p.x*.37,.793-.62*v);
		vec3 skin=texture(leaf,uv).rgb;
		vec2 groove=texture(grooves,uv).rg-.5;
		float stem=1.-smoothstep(.003,.013,x);
		float rib=abs(fract((v-x*(.38+.92*v))*7.+.31)-.5);
		float vein=max(stem,(1.-smoothstep(.009,.046,rib))*(1.-smoothstep(.09,.4,x)));
		vec3 body=COLOR.rgb*(.42+skin.g*2.36+.15*x);
		body=mix(body,vec3(.22,.24,.064),vein*.46);
		vec3 N=normalize(NORMAL*sign(dot(NORMAL,VIEW)));
		vec3 grad=dFdx(VERTEX)*dFdy(p.y)-dFdy(VERTEX)*dFdx(p.y);
		vec3 across=grad*inversesqrt(max(1.e-15,dot(grad,grad)));
		NORMAL=normalize(N+across*(groove.x+.13*stem)+cross(N,across)*groove.y);
		AO=.58+.39*v;
		ALBEDO=body;
		ROUGHNESS=.47+.26*skin.g+.19*vein;
		SPECULAR=.21;
		BACKLIGHT=body*vec3(1.09,1.04,.53);
	} else {
		ALBEDO=vec3(.067,.052,.026);
		ROUGHNESS=.92;
	}
}
