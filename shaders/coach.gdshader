shader_type spatial;
#include "res://shaders/fractal.gdshaderinc"

uniform vec4 tint : source_color;
uniform vec2 finish;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : hint_normal, filter_linear_mipmap, repeat_enable;
uniform int kind; // enamel, black trim, tire, canvas, brightwork
varying vec3 local;
varying vec3 axis;

void vertex() {
	local=VERTEX;
	axis=NORMAL;
}

void fragment() {
	vec3 p=local;
	vec3 n=normalize(axis);
	vec3 w=pow(abs(n),vec3(6.));
	w/=max(.001,dot(w,vec3(1.)));
	vec2 plane=vec2(p.x+p.z,p.y+.74*p.z);
	vec3 soil=texture(dirt,p.zy*1.31).rgb*w.x+texture(dirt,p.xz*1.31).rgb*w.y+texture(dirt,p.xy*1.31).rgb*w.z;
	vec2 pits=texture(grit,plane*1.85).rg-.5;
	float edge=1.-max(max(abs(n.x),abs(n.y)),abs(n.z));
	float mud;
	float fleck=field(plane*132.);
	float fine=field(plane*51.);
	float streak=field(plane*vec2(43.,3.));
	float noise=soil.r*1.2+.21*fine+.27*fleck+.21*streak;
	float scuff=smoothstep(.69,.93,fleck+.33*pits.y)*smoothstep(.015,.22,edge);
	vec3 base=tint.rgb*(.87+.18*streak+.12*fine);
	if(kind==2){
		float rim=length(p.yz);
		mud=smoothstep(.45,.88,noise)*smoothstep(.22,.44,rim);
		base*=.84+fine*.52;
	}else{
		float spray=1.-smoothstep(.36,1.02,length(vec2(abs(p.z)-1.24,p.y-.42)));
		float runoff=.42*(1.-smoothstep(.57,1.34,p.y))+.21*spray;
		float splash=field(vec2(p.z+p.x,p.y)*vec2(12.,24.));
		runoff+=.22*(splash-.49)+.12*(1.-smoothstep(.59,.88,p.y));
		mud=smoothstep(.845,1.08,noise+runoff)*(1.-smoothstep(.98,1.58,p.y));
		if(kind==0){
			float scratches=field(plane*vec2(7.,520.));
			scuff+=.5*smoothstep(.89,.97,scratches)*smoothstep(.64,.84,fine);
			base=mix(base,vec3(.125,.099,.073),scuff);
		}else if(kind==3){
			float thread=sin(plane.x*774.)*sin(plane.y*774.);
			base*=.71+soil.r*.94+.13*thread*(1.-smoothstep(.7,2.4,length(VERTEX)))+.84*edge;
			float seam=abs(fract(plane.x*8.+streak*.14)-.5);
			base*=1.-.18*(1.-smoothstep(.0,.09,seam));
			mud=0.;
		}
	}
	ALBEDO=mix(base,soil*vec3(.65,.55,.42)+vec3(.021,.016,.013),mud);
	METALLIC=finish.y*(1.-mud);
	ROUGHNESS=clamp(mix(finish.x+.16*(streak-.4)+.21*scuff,.83,mud),.16,.99);
	CLEARCOAT=kind==0 ? .52*(1.-mud)*(1.-scuff) : 0.;
	CLEARCOAT_ROUGHNESS=.37;
	vec3 deriv=vec3(pits.x,pits.y,-pits.x);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*deriv*(.07+.94*mud+(kind==3?.37:0.)));
}
