shader_type spatial;
#include "res://shaders/tree_motion.gdshaderinc"
#include "res://shaders/fractal.gdshaderinc"

uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cavities : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fissures : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform float terrain_width;
uniform bool oak;
uniform bool broad;
uniform bool snag;
varying float vanish;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tone = vec3(.6);
varying vec3 local;
varying vec3 wp;
void vertex(){
	local=VERTEX;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(local.y<.95){
		float ground=textureLod(terrain,wp.xz/terrain_width+.5,0.).r;
		float slope=ground-MODEL_MATRIX[3].y;
		float root=1.-smoothstep(.0,.95,local.y);
		VERTEX.y+=clamp(slope-.085,-2.5,.61)*root/max(.1,length(MODEL_MATRIX[1].xyz));
	}
	float d=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	// Hold the centreline and narrow twigs still. Displace both edges of
	// the UV seam identically, sampling the same scan as the fragment.
	if(!driving_profile && d<9. && COLOR.a>.18){
		vec2 coords=UV+fract(MODEL_MATRIX[3].xz*vec2(2.89,4.15));
		float plate=oak ? textureLod(cavities,coords,3.).r-.76 : textureLod(bark,coords,3.).r-.21;
		VERTEX+=NORMAL*clamp(plate*.039,-.018,.011)*COLOR.a*(1.-smoothstep(3.,9.,d));
	}
	vanish=broad ? broad_transition(d) : (snag ? smoothstep(90.,120.,d) : bough_transition(d));
	if(vanish>=1.) VERTEX=vec3(0.);
}
void fragment(){
	float fade=snag ? vanish : smoothstep(.39,1.,vanish);
	if(driving_target.w>0. && length(VERTEX)<14.){
		fade=max(fade,1.-sight_clearance(wp,CAMERA_POSITION_WORLD));
	}
	if(fade>0. && lod_sample(FRAGCOORD.xy)<fade)discard;
	vec2 uv=UV+fract(MODEL_MATRIX[3].xz*vec2(2.89,4.15));
	float close_up=1.-smoothstep(1.2,4.7,length(VERTEX));
	if(oak && !driving_profile && close_up>0.) {
		vec2 dir=vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
		float groove=texture(cavities,uv).r-.74;
		uv+=dir*groove*.013*close_up;
	}
	vec3 wood=texture(bark,uv).rgb;
	// Preserve the longitudinal plates of the oak. Neutralise the green
	// baked into the scan before placing local growth at the damp roots.
	if(oak){
		float value=dot(wood,vec3(.27,.62,.11));
		wood=mix(wood,value*vec3(1.20,1.,.78),.59);
	}
	vec3 detail=wood;
	vec3 normal=texture(relief,uv).rgb;
	float access=1.;
	float near_detail=(1.-driving_target.w)*(1.-smoothstep(3.7,9.5,length(VERTEX)));
	if(near_detail>.0){
		if(oak){
			float opening=texture(cavities,uv).r;
			access=mix(1.,smoothstep(.12,.93,opening),near_detail);
			wood*=mix(1.,.58+.54*opening,near_detail);
			// Keep the small cracks subordinate to the grooves in the scan.
			vec2 pores=texture(relief,uv*4.+.12).rg-.5;
			normal.xy+=near_detail*.39*pores;
			detail=wood;
		}else{
			detail=mix(wood,texture(bark,uv*4.+.12).rgb,near_detail);
			vec2 pores=texture(relief,uv*4.+.12).rg-.5;
			vec2 fissure=texture(fissures,uv*vec2(2.,.64)).rg-.5;
			normal.xy+=near_detail*(pores*.38+fissure*.62);
			if(!broad) {
				// On old pines the raised scales weather to a paler grey.
				// Use the scan for both the colour break and the crease occlusion.
				float scale=smoothstep(.062,.31,wood.r+.07*fissure.x);
				float split=smoothstep(.018,.12,wood.r);
				access=mix(1.,.59+.41*split,near_detail);
				vec3 dry=vec3(.84,.82,.73)*dot(detail,vec3(.37,.50,.13));
				wood+=dry*scale*near_detail*.52;
			}
			wood*=mix(1.,clamp(.98+.57*fissure.x+.48*pores.y,.58,1.29),near_detail);
		}
	}
	// Damp flutes collect moss. Finer pale patches break up the higher bark.
	vec2 across=wp.xz*2.24+local.y*vec2(.81,-1.42);
	float damp=field(across*.81);
	float grain_mask=field(across*13.)*.26+detail.g;
	float moss=smoothstep(.78,1.03,damp+grain_mask-.16*max(0.,local.y));
	float lichen=smoothstep(.746,.94,damp+.78*grain_mask);
	vec3 base=(wood+detail*.22)*COLOR.rgb*tone;
	base=mix(base,vec3(.225,.215,.142)*(.46+wood.g),lichen*.38);
	base=mix(base,vec3(.093,.104,.032)*(.31+detail.g*3.7),moss*.5);
	if (oak && near_detail>.0) {
		float up=dot(mat3(INV_VIEW_MATRIX)*NORMAL,vec3(0.,1.,0.));
		float moist=1.-smoothstep(.0,4.9,local.y);
		vec2 uv_moss=vec2(wp.x+wp.z*.45,wp.y+wp.z*.75)*1.3;
		vec3 cover=texture(moss_tex,uv_moss).rgb;
		float patch=smoothstep(.78,1.02,damp+grain_mask+.32*moist+.27*up-.26);
		base=mix(base,cover*vec3(.36,.51,.19)*(.69+wood.g),patch*.65*near_detail);
	}
	ALBEDO=base*mix(.46,1.,smoothstep(-.1,.81,local.y));
	AO=.35+.65*access;
	NORMAL_MAP=normal;
	NORMAL_MAP_DEPTH=1.32;
	float wetness=(1.-smoothstep(.15,1.4,local.y))*damp;
	ROUGHNESS=.81+.12*(1.-access)-.14*moss-.16*wetness;
	SPECULAR=.19;
}
