shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/tree_motion.gdshaderinc"

// Each Blender mesh has one surface. The integer U band identifies the tissue.
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool timber;
uniform bool fallen;
uniform vec2 reach;
varying float fade;
varying float access;
varying float scatter;
varying vec3 local;
void vertex(){
	local=VERTEX;
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	float d=distance(root,eye);
	float range_m=driving_profile ? reach.y : reach.x;
	fade=smoothstep(range_m*.69,range_m,d);
	access=mix(.39,1.,smoothstep(-.023,timber ? .54 : .62,VERTEX.y));
	scatter=leaf_scatter(root-eye);
	if(!timber){
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float w=.65*sin(TIME*1.61+dot(p.xz,vec2(.31,.49)))+.35*cos(TIME*2.83+p.x*.85+p.y*.32);
		VERTEX.xz+=vec2(.067,.041)*w*pow(max(VERTEX.y,0.),1.75);
		fade=max(fade,1.-sight_clearance(p,eye));
	}
	if(fade>=1.) VERTEX=vec3(0.);
}
void fragment(){
	if(fade>0. && lod_sample(FRAGCOORD.xy)<fade) discard;
	vec2 uv=vec2((fract(UV.x)-.01)/.98,UV.y);
	vec3 base=COLOR.rgb;
	ROUGHNESS=.81;
	SPECULAR=.22;
	float band=floor(UV.x);
	if(timber){
		if(band==1.){
			// The bark flows around the split end. Age breaks the outer
			// plates into dark grey and warmer strips along the grain.
			vec2 st=uv*vec2(1.49,fallen ? 2.17 : 1.53);
			vec3 grain=texture(bark,st).rgb;
			base=grain*mix(vec3(1.12,1.1,1.04),base,.55);
			float value=dot(base,vec3(.28,.59,.13));
			base=mix(base,vec3(1.07,1.,.93)*value,.35);
			NORMAL_MAP=texture(relief,st).rgb;
			NORMAL_MAP_DEPTH=1.26;
			float wet=1.-smoothstep(.0,.31,local.y);
			base*=1.-.37*wet;
			ROUGHNESS-=.19*wet;
		}else if(band==2.){
			float ring=length(uv-.5)+.015*sin(21.*uv.x+17.*uv.y);
			float contrast=1.-smoothstep(3.,9.,length(VERTEX));
			base*=.68+.18*contrast*cos(ring*228.);
			base*=.25+1.27*texture(bark,vec2(uv.x*2.,uv.y)).r;
			NORMAL_MAP=texture(relief,uv).rgb;
			NORMAL_MAP_DEPTH=.86;
		}else if(band==3.){
			float bands=uv.y+.048*sin(uv.x*15.)+.027*sin(uv.x*27.);
			base*=.57+.14*sin(41.*bands)+.072*cos(79.*bands);
			ROUGHNESS=.64;
		}
	}else if(band==0. || band==4.){
		float side=abs(2.*uv.x-1.);
		float sharp=1.-smoothstep(1.7,6.,length(VERTEX));
		float rib=1.-smoothstep(.014,.076,side);
		float vein=uv.y*9.-.95*side+.136*side*side;
		float net=smoothstep(.86,.99,cos(6.283*vein));
		base*=.91+sharp*(.34*rib+.19*net+.078*sin(uv.x*41.+uv.y*23.))+.105*side;
		ROUGHNESS=.61+.16*side;
		SPECULAR=.28;
		BACKLIGHT=base*vec3(1.32,1.16,.64)*(.37+1.29*scatter)*(1.-.44*rib);
	}
	AO=access;
	ALBEDO=base*access;
}
