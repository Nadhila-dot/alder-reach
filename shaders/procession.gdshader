shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D fibre : source_color, repeat_enable, filter_linear_mipmap;
uniform bool relic = false;
uniform bool timber = false;
varying vec3 local;
varying vec3 plane;
void vertex(){
	local=VERTEX;
	plane=abs(NORMAL);
}
void fragment(){
	vec3 p=local*(timber ? 0.7 : 3.7);
	vec3 w=pow(plane,vec3(4.));
	w/=max(.001,dot(w,vec3(1.)));
	float salt=dot(w,vec3(texture(fibre,p.zy).g, texture(fibre,p.xz).g, texture(fibre,p.xy).g));
	vec3 dye=COLOR.rgb;
	float metal=smoothstep(.3,.55,dye.r)*(1.-smoothstep(.12,.23,dye.b));
	float sheen=1.-smoothstep(.01,.035,dye.g);
	ALBEDO=dye*(timber ? .28+3.2*salt : .74+1.95*salt);
	ROUGHNESS=clamp(.83-.36*metal-.25*sheen+.18*salt,.27,.98);
	METALLIC=.42*metal;
	// The only hot highlights on the cast are glass eyes and the scarlet cord.
	float glint=smoothstep(.79,.96,dye.r)*(1.-smoothstep(.25,.39,dye.b));
	float knot=smoothstep(.31,.41,dye.r)*(1.-smoothstep(.015,.043,dye.g));
	EMISSION=dye*((relic ? .024 : .073)+glint*2.7+knot*.5);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
