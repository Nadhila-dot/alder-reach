shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/tree_motion.gdshaderinc"
uniform sampler2D blade_color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blade_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D blade_normal : hint_normal, filter_linear_mipmap, repeat_disable;

uniform bool broad = true;
varying vec3 outward;
varying float phase;
varying float shade;
varying float backlit;

void vertex(){
	// Work in world space for the weight of the shoot and the small petiole
	// motion. Every vertex of one blade turns around the same attachment.
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 local=VERTEX;
	vec3 root=CUSTOM0.xyz;
	float growth=clamp(root.y,0.,1.);
	float arc=4.*growth*(1.-growth);
	vec3 attachment=(MODEL_MATRIX*vec4(root,1.)).xyz+INSTANCE_CUSTOM.xyz*arc;
	float dist=distance(eye,attachment);
	float size=(1.-smoothstep((broad ? .677 : .31)*leaf_range,leaf_range,dist))*smoothstep(.14,.47,dist);
	size*=sight_clearance(attachment,eye);
	phase=CUSTOM0.w;
	vec3 axis=mat3(MODEL_MATRIX)*(local-root);
	// Long boughs can be several metres long. Cap the size of each
	// individual needle or leaf while keeping the attachment fixed.
	if (phase>0.) {
		float scale=length(MODEL_MATRIX[1].xyz);
		axis*=clamp((broad ? 1.17 : 1.56)/max(scale,.01),broad ? .68 : .42,1.);
	}
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float flex=0.;
	if(broad && phase>.0) {
		float shake=phase*36.7+dot(attachment,vec3(.53,1.32,.89));
		vec2 direction=vec2(cos(shake),sin(shake));
		float flutter=dot(direction,leaf_motion.zw)+.42*dot(direction,leaf_motion.xy);
		flex=UV.y*.06*flutter*breeze(attachment);
	}
	float rest_length=length(axis);
	axis+=n*rest_length*flex;
	axis*=rest_length/max(.00001,length(axis));
	vec3 wind=crown_wind(attachment,INSTANCE_CUSTOM.w+attachment.y-MODEL_MATRIX[3].y,
		(broad ? .041 : .025)*growth,TIME);
	vec3 p=attachment+wind+axis*size;
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
	outward=normalize(n-normalize(axis+vec3(.0001))*flex);
	shade=.62+.38*growth;
	backlit=0.;
	if (broad) {
		shade*=.68+.4*COLOR.a;
		COLOR.rgb*=riparian_tint(vec3(0.,MODEL_MATRIX[3].y-INSTANCE_CUSTOM.w,0.));
		backlit=leaf_scatter(attachment-eye);
	}
}

void fragment(){
	vec3 n=normalize(outward);
	// The reverse of a leaf is paler, and transmits warm sunlight.
	vec3 view_n=mat3(VIEW_MATRIX)*n;
	float underside=step(dot(view_n,VIEW),0.);
	NORMAL=view_n*(1.-2.*underside);
	if (UV.x<0.) {
		ALBEDO=vec3(.064,.035,.016)*shade;
		SPECULAR=.1;
		ROUGHNESS=.94;
	} else if (broad) {
		// Leaf001 has opposite faces side by side. Keep the stem of both
		// faces on the centre line and flip only the grain on the underside.
		// Offset the two margins along the midrib to break up identical
		// outlines. Small lobes line up approximately with the major veins.
		float rib=UV.y*27.2+phase*2.3+step(.5,UV.x)*.67;
		float lobe=sin(PI*UV.y)*(.105*sin(rib)+.042*cos(rib*2.));
		vec2 uv=vec2(.248+.442*(UV.x-.5)*(1.+lobe),.860-.766*UV.y);
		float mask=texture(blade_mask,uv,-.22).r;
		vec2 top=vec2(.992-uv.x,uv.y+.003);
		vec3 skin=texture(blade_color,mix(top,uv,underside),-.16).rgb;
		vec2 relief=texture(blade_normal,uv).rg*2.-1.;
		// Follow the moving petiole frame. Screen derivatives give the two
		// surface tangents after twist, wind and nonuniform instance scaling.
		vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
		vec2 tx=dFdx(uv), ty=dFdy(uv);
		vec3 side=cross(dy,NORMAL), along=cross(NORMAL,dx);
		vec3 u=side*tx.x+along*ty.x, v=side*tx.y+along*ty.y;
		float norm=inversesqrt(max(1e-16,max(dot(u,u),dot(v,v))));
		NORMAL=normalize(NORMAL+.68*(u*relief.x-v*relief.y)*norm);
		if (mask<.41) discard;
		float vein=max(smoothstep(.205,.43,skin.g),1.-smoothstep(.003,.013,abs(uv.x-.248)));
		float edge=1.-smoothstep(.41,.87,mask);
		float luma=clamp(.125+skin.g*2.02,.22,1.12);
		vec3 body=COLOR.rgb*shade*luma*mix(vec3(.82,1.13,.98),vec3(1.22,1.,.64),phase);
		body*=mix(vec3(1.),vec3(1.37,1.13,.87),vein);
		body*=mix(vec3(1.),vec3(1.17,.94,.68),edge);
		body*=clamp(.76+skin*vec3(1.48,.89,1.1),vec3(.72),vec3(1.24));
		// Shift backlit green leaves toward olive and gold while retaining
		// cooler undersides in shade. Preserve the autumn pigments.
		float green=smoothstep(.0,.07,COLOR.g-COLOR.r);
		float sunward=green*backlit*(.48+.52*COLOR.a);
		body=mix(body,vec3(body.g*.91,body.g,body.b*.62),sunward*.87);
		body.r+=green*body.g*.049;
		ALBEDO=body*(1.+.19*underside);
		EMISSION=body*vec3(.083,.126,.147)*(.53+.47*COLOR.a)*(.78+.55*underside);
		// Let the directional light's shadow attenuate transmission through
		// the mesophyll. Veins and folded edges absorb more of the beam.
		float optical=.52+1.19*vein+.31*edge;
		vec3 transmission=exp(-vec3(.86,.54,1.62)*optical);
		AO=.54+.46*COLOR.a;
		SPECULAR=.29;
		ROUGHNESS=.47+.21*underside+.14*vein;
		BACKLIGHT=body*vec3(2.82,1.93,1.17)*transmission*(.67+.33*COLOR.a)*(1.03+1.38*backlit);
	} else {
		vec3 body=COLOR.rgb*shade*vec3(.132,.215,.11)*(.62+.73*UV.y);
		ALBEDO=body;
		BACKLIGHT=body*vec3(1.48,1.67,.89);
		EMISSION=body*vec3(.013,.032,.059);
		SPECULAR=.15;
		ROUGHNESS=.78;
	}
}
