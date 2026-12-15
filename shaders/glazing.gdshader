shader_type spatial;
uniform sampler2D deposits : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 uv=vec2(p.x+p.z,p.y);
	float grit=texture(deposits,uv*1.65).r;
	float edge=1.-smoothstep(1.34,1.52,p.y);
	float dust=clamp((edge*.83+.105)*grit,0.,.4);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),5.);
	ALBEDO=mix(vec3(.013,.028,.033),vec3(.31,.24,.165),dust);
	ROUGHNESS=.145+dust;
	SPECULAR=.38;
	ALPHA=clamp(.41+.5*f+dust,.41,.95);
}
