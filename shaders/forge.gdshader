shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D boards : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float metal = .7;
uniform bool timber = false;
uniform bool enamel = false;
varying vec3 local;
varying vec3 axis;
varying float wear;
void vertex(){
	local=VERTEX;
	axis=NORMAL;
	wear=COLOR.r;
}
void fragment(){
	// Local projections keep chips, scratches and oil on moving parts.
	vec3 w=pow(abs(axis),vec3(5.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 q=local*vec3(2.13,2.13,2.13);
	if(timber) q*=vec3(4.,1.,.32);
	vec3 grain=texture(grain_map,q.xy).rgb*w.z+texture(grain_map,q.zy).rgb*w.x+texture(grain_map,q.xz).rgb*w.y;
	float pitting=grain.g;
	float oil=smoothstep(.18,.69,grain.r+.13*pitting);
	float polish=smoothstep(.45,.9,wear*.79+pitting*.44+.58*grain.b);
	vec3 paint=tint*(.47+.66*oil+.51*pitting);
	if(timber) {
		vec2 st=vec2(local.x+local.y*.94,local.z+local.y*.15)*.88;
		paint*=.32+texture(boards,st).rgb*3.7;
	}
	vec3 rust=vec3(.135,.062,.029)*(.27+.82*pitting);
	float patina=smoothstep(.74,1.02,grain.r*.81+(1.-pitting)*.34);
	paint=mix(paint,rust,patina*.75);
	vec3 edge=enamel?vec3(.19,.18,.155):mix(paint,vec3(.48,.406,.312),.43);
	ALBEDO=mix(paint,edge,polish*(timber?.26:.86));
	ROUGHNESS=clamp(.62-.19*oil+.17*patina-.22*polish+.15*(pitting-.5),.19,.85);
	METALLIC=mix(metal,.8,polish*float(!timber))*(1.-.47*patina);
	// Micro-relief using derivatives in the tangent plane of the actual mesh.
	vec3 tx=dFdx(VERTEX),ty=dFdy(VERTEX);
	vec3 r1=cross(ty,NORMAL),r2=cross(NORMAL,tx);
	float det=dot(tx,r1);
	float h=(pitting+.32*grain.r-.53*grain.b)*.00063;
	vec3 tilt=sign(det)*(dFdx(h)*r1+dFdy(h)*r2)/max(abs(det),1.e-10);
	NORMAL=normalize(NORMAL-clamp(tilt,vec3(-.29),vec3(.29)));
	AO=.77+.23*oil;
}
