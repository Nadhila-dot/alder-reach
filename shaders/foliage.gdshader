shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D leaves : source_color, filter_linear_mipmap;
uniform sampler2D shelter : filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform sampler2D soil : filter_nearest, repeat_disable;
uniform float stiffness;
uniform float clip;
uniform float fade_end;
uniform float fade_start;
uniform float field_width;
global uniform bool driving_profile;
varying float cutoff;
void vertex(){
	vec2 root=(MODEL_MATRIX*vec4(UV2.x,0.,UV2.y,1.)).xz;
	float d=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float fade=driving_profile?smoothstep(fade_start*.76,fade_end*.77,d):smoothstep(fade_start,fade_end,d);
	cutoff=clip-.058*smoothstep(17.,44.,d)+fade*.41;
	if(fade>=1. || textureLod(soil,root/432.+.5,0.).r<.5){
		VERTEX=vec3(0.);
	}else{
		vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float base=textureLod(relief,wp.xz/field_width+.5,0.).r;
		float shade=textureLod(shelter,root/432.+.5,0.).r;
		float gust=sin(dot(root,vec2(.094,.135))+TIME*1.31);
		float wind=gust+.49*sin(TIME*3.2+dot(wp.xz,vec2(.85,1.7)));
		VERTEX.y*=1.-fade;
		VERTEX.y+=(base-MODEL_MATRIX[3].y-.045)/max(.001,length(MODEL_MATRIX[1].xyz));
		VERTEX.xz+=vec2(1.,.42)*wind*stiffness*(1.-UV.y)*(1.-UV.y);
		COLOR.rgb*=mix(vec3(1.06,.96,.86),vec3(.48,.66,.79),shade);
	}
}
void fragment(){
	vec4 tex=texture(leaves,UV,-.48);
	if(tex.a<cutoff)discard;
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=cutoff;
	float tip=1.-UV.y;
	vec3 base=tex.rgb*COLOR.rgb*mix(vec3(.53,.69,.58),vec3(1.13,1.32,1.09),tip);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.0,1.43,.0));
	AO=.5+.5*tip;
	ALBEDO=mix(base,vec3(dot(base,vec3(.28,.54,.18))),.13)*vec3(1.06,.89,.85);
	ROUGHNESS=.91;
	BACKLIGHT=ALBEDO*vec3(1.12,1.06,.56);
}
