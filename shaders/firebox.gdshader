shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float heat;
varying vec2 p;
void vertex(){
	p=vec2(VERTEX.x/.514+.5,(VERTEX.y-1.609)/.262);
}
void fragment(){
	vec2 uv=p;
	uv.x+=.04*sin(uv.y*5.+clock*4.)+.024*sin(uv.y*11.-clock*6.);
	float draft=clock*(.54+.45*heat);
	vec2 flame=vec2(uv.x*2.,uv.y*.5-draft);
	float flame_a=texture(grit,flame).r;
	float flame_b=texture(grit,flame*vec2(1.8,1.5)+flame_a*.16-vec2(0.,draft)).r;
	float tongues=(1.-p.y)*.56+flame_a*.46+flame_b*.29+.35*heat;
	float coke=texture(grit,uv*vec2(1.97,1.02)).r;
	float fuel=1.-smoothstep(.19,.37,p.y-coke*.17);
	float power=mix(tongues,coke*1.27+.18*heat,fuel);
	power-=.47*smoothstep(.32,.55,abs(p.x-.5));
	vec3 col=mix(vec3(.039,.004,.001),vec3(1.9,.115,.002),smoothstep(.43,.84,power));
	col=mix(col,vec3(4.5,1.5,.041),smoothstep(.83,1.15,power));
	col+=vec3(2.,2.,.61)*smoothstep(1.12,1.37,power);
	ALBEDO=col;
}
