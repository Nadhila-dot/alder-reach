shader_type spatial;
#include "res://shaders/chassis_shadow.gdshaderinc"
// The same road, humus and exposure masks as the full material. Reuse the
// broad colour map for rut breakup to avoid multi-octave noise on integrated GPUs.
uniform sampler2D grass_ground : source_color, filter_linear_mipmap;
uniform sampler2D forest_ground_04 : source_color, filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rocky_trail_n : hint_normal, filter_linear_mipmap;
uniform sampler2D rock_face_03 : source_color, filter_linear_mipmap;
uniform sampler2D rock_face_03_n : hint_normal, filter_linear_mipmap;
uniform sampler2D aerial_grass_rock : source_color, filter_linear_mipmap;
uniform sampler2D shelter : filter_linear_mipmap, repeat_disable;
varying vec3 pos;
varying vec3 up;

void vertex(){
	pos=VERTEX;
	up=NORMAL;
}

void fragment(){
	vec2 p=pos.xz;
	vec3 n=normalize(up);
	vec3 macro=texture(aerial_grass_rock,p/48.).rgb;
	float micro=texture(aerial_grass_rock,p/5.2).g;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Convert the colour samples used as scalar masks to linear values.
	macro=pow(macro,vec3(2.2));
	micro=pow(micro,2.2);
#endif
	float upland=smoothstep(196.,354.,length(p));
	float cliff=max(upland,smoothstep(.095,.38,1.-n.y+micro*.18));
	float root=COLOR.b;
	float cover=max(root,smoothstep(.28,.84,COLOR.g));
	vec3 field=texture(grass_ground,p/4.3).rgb*vec3(.76,1.,.51);
	vec3 litter=texture(forest_ground_04,p/3.15).rgb;
	vec3 base=mix(field,litter*(1.-.25*root),cover)*(.61+macro.r*1.4+micro*.92);

	float road=COLOR.r*10.+8.*(1.-smoothstep(14.,16.,abs(p.x-22.)))*(1.-smoothstep(3.,5.,abs(p.y+114.)));
	float cut=abs(road-.94+.37*(micro-.17));
	float track=1.-smoothstep(.1,.41,cut);
	float path=1.-smoothstep(1.31,2.64,road+(micro-.12)*4.+(macro.r-.14)*2.4);
	float damp=smoothstep(.16,.38,micro+.12*track)*path;
	float shore=1.-smoothstep(.26,1.12,pos.y+macro.r*1.9);
	float pool=smoothstep(.335,.398,micro+.102*track)*path;
	vec3 gravel=texture(rocky_trail,p/3.6).rgb*vec3(.85,.69,.53);
	gravel*=mix(.76,1.24,smoothstep(.04,.25,macro.r))*(1.-.51*track)*(1.-.48*damp);
	float edge=smoothstep(.016,.16,1.-n.y+.12*root)*smoothstep(2.5,5.,road);
	base*=mix(vec3(1.),mix(vec3(.5,.67,.61),vec3(1.26,1.13,.8),smoothstep(.045,.24,micro)),edge);
	base=mix(base,gravel,max(path,shore));
	vec2 rut=texture(rocky_trail_n,p/3.6).rg*2.-1.;
	vec3 bump=vec3(rut.x,0.,-rut.y)*mix(.23,.96,path);
	if(cliff>0.){
		vec3 q=pos*vec3(.231,.284,.231);
		vec3 w=pow(abs(n),vec3(4.));
		w/=dot(w,vec3(1.));
		vec3 rock=texture(rock_face_03,q.zy).rgb*w.x+texture(rock_face_03,q.xz).rgb*w.y+texture(rock_face_03,q.xy).rgb*w.z;
		float snow=smoothstep(113.,137.,pos.y+macro.g*134.-(1.-n.y)*64.-6.)*upland;
		base=mix(base,mix(rock*(.75+macro.r*1.8),vec3(.77,.84,.92),snow),cliff);
		vec2 r=texture(rock_face_03_n,vec2(q.x+q.z,q.y+.26*q.z)).rg*2.-1.;
		bump=mix(bump,vec3(r.x,-r.y,r.x)*.67,cliff);
	}
	vec3 face=normalize(n+bump-n*dot(bump,n));
	NORMAL=normalize(mat3(VIEW_MATRIX)*mix(face,vec3(0.,1.,0.),pool));
	float shade=texture(shelter,p/432.+.5).r;
	ALBEDO=base*chassis_light(pos)*mix(vec3(1.),vec3(.33,.42,.46),shade);
	ROUGHNESS=mix(.93-.28*damp,.29,pool);
	SPECULAR=.2+.12*pool;
	AO=1.-.25*root-.16*track;
	EMISSION=vec3(.037,.055,.094)*upland;
}
