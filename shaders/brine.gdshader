shader_type spatial;
uniform sampler2D salt:repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 p=(UV-.5)*vec2(11.,11.6);
	float t=TIME*.27;
	float ripple=texture(salt,p*.27+vec2(.02,-.017)*t).g;
	float rings=sin(length(p-vec2(-.85,.21))*24.-t*8.+ripple*3.);
	float streak=pow(max(0.,1.-abs(p.x+.31+.31*ripple)),4.);
	NORMAL=normalize(NORMAL+vec3(.031*rings,.032*ripple,.026*ripple));
	ALBEDO=vec3(.007,.023,.029)*(.4+.6*ripple);
	EMISSION=vec3(.035,.122,.13)*(streak*(.43+.4*rings)+.27*smoothstep(.51,.87,ripple));
	ROUGHNESS=.21;
	METALLIC=.53;
}
