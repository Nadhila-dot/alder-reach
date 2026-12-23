shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/tree_motion.gdshaderinc"
#include "res://shaders/fir.gdshaderinc"
#include "res://shaders/spray_filter.gdshaderinc"

uniform sampler2D needles : filter_linear_mipmap, repeat_disable;
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform sampler2D leaf_light : filter_linear_mipmap, repeat_disable;
uniform bool deciduous = false;
uniform bool fine = false;
varying float cutoff;
varying float coverage;
varying float exposed;
varying float scattering;
varying vec3 outward;
varying vec3 tint;
varying float flutter;
varying vec3 foliage_position;

void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bool shadow_view=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,INV_VIEW_MATRIX[3].xyz)>.01;
	foliage_position=shadow_view ? vec3(0.,0.,75.) : wp-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	float d=distance(origin,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float tip=deciduous ? 1.-fract(UV.y*2.) : 1.-UV.y;
	float movement=(deciduous ? .041 : .033)*tip;
	VERTEX+=local_wind(MODEL_MATRIX,wp,VERTEX.y,movement,TIME);
	// One continuous response around the whole spray, including its reverse.
	outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	flutter=0.;
	float seed=fract(dot(origin.xz,vec2(.2134,.7748)));
	float patch=sin(dot(wp,vec3(1.81,.77,-1.13)))+.39*cos(wp.y*5.4+wp.x*2.71);
	tint=COLOR.rgb*mix(vec3(1.11,.82,.78),vec3(.87,1.09,1.08),seed)*(.99+.133*patch);
	cutoff=.466-.029*smoothstep(11.,39.,d);
	exposed=1.;
	scattering=leaf_scatter(wp-MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	if(deciduous){
		flutter=sin(dot(wp,vec3(2.3,.96,1.6))+TIME*2.13)*.026*tip*breeze(wp);
		cutoff=.415+.029*smoothstep(6.,32.,d);
		exposed=COLOR.a;
		tint*=riparian_tint(origin);
	}
	// Per-tree transitions keep a whole tile from changing in one frame.
	float handoff=deciduous ? broad_transition(d) : bough_transition(d);
	coverage=handoff;
	if (coverage>=1.) VERTEX=vec3(0.);
	if(fine) {
		cutoff+=.68*smoothstep(9.,14.,d);
		if(d>=14.) VERTEX=vec3(0.);
	}
}
void fragment(){
	vec2 size_px=deciduous ? vec2(768.,512.) : vec2(1536.,768.);
	vec2 dx=spray_grad(dFdx(UV),size_px),dy=spray_grad(dFdy(UV),size_px);
	// The eye sees individual blades and needle clusters at short range.
	float distance_to_eye=length(foliage_position);
	if(deciduous && distance_to_eye<leaf_range*.63) discard;
	// Thin out grazing angles where a whole twig would project to one streak.
	vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
	float facing=abs(dot(face,VIEW))*inversesqrt(max(1e-18,dot(face,face)));
	float edge=(1.-smoothstep(.014,.156,facing))*(1.-smoothstep(5.,21.,-VERTEX.z));
	// Preserve the woody twig and needle silhouette as 3D needles grow
	// into it. Only separate, fully modelled broad leaves replace a spray.
	float replace=deciduous && leaf_range>.0 ? 1.-smoothstep(leaf_range*.63,leaf_range*.975,distance_to_eye) : 0.;
	if (!deciduous) replace=.19*(1.-smoothstep(.5,4.6,distance_to_eye)) + 1.-smoothstep(.36,1.37,distance_to_eye);
	float clearance=distance_to_eye<13. ? 1.-sight_clearance(foliage_position+CAMERA_POSITION_WORLD,CAMERA_POSITION_WORLD) : 0.;
	// Recede along actual needle and leaf edges, never a screen-door grid.
	float extra=fine ? .31*smoothstep(5.,13.,distance_to_eye) : 0.;
	float threshold=mix(cutoff,1.01,smoothstep(.29,1.,coverage))+edge*.72+extra+max(replace,clearance);
	// Reject empty texels before fetching leaf slopes and computing lighting.
	vec4 tex;
	vec3 base;
	vec3 n=normalize(outward);
	if (deciduous) {
		vec4 light_map=textureGrad(leaf_light,UV,dx,dy);
		if (light_map.a<threshold) discard;
		tex=textureGrad(leaves,UV,dx,dy);
		tex.a=light_map.a;
		// The twig texture stores slopes for separate leaves, allowing each
		// to turn toward the light independently of its neighbours.
		vec3 along=normalize(cross(n,vec3(.001,1.,.003)));
		vec2 slope=tex.rg*2.-1.;
		n=normalize(n+along*(slope.x*.73+flutter)+cross(n,along)*slope.y*.73);
		float blade=smoothstep(.18,.32,tex.b);
		float access=clamp(light_map.r*exposed,.29,1.);
		float thin=light_map.g*blade;
		vec3 pigment=mix(vec3(.915,.96,1.01),vec3(1.46,.97,.58),light_map.b);
		base=tint*tex.b*mix(tex.b,.77,.24)*pigment;
		base=mix(vec3(.047,.024,.009),base,blade)*(.64+.47*access);
		EMISSION=base*vec3(.068,.097,.12)*access*(.61+.51*thin);
		EMISSION+=base*vec3(.83,.43,.084)*thin*access*access*scattering;
		// Keep the lighting coherent across front and back facing sprays.
		vec3 adjusted=mat3(VIEW_MATRIX)*n;
		adjusted*=dot(adjusted,VIEW)<0. ? -1. : 1.;
		NORMAL=adjusted;
		AO=access;
		ROUGHNESS=.84-.19*thin*access;
		SPECULAR=.29*access;
		BACKLIGHT=base*vec3(1.54,1.39,.76)*thin*access*(.86+scattering*1.84);
	} else {
		tex=textureGrad(needles,UV,dx,dy);
		if (tex.a<threshold) discard;
		base=fir_surface(tex.rgb,n)*tint;
		NORMAL=mat3(VIEW_MATRIX)*n;
		ROUGHNESS=.845;
		SPECULAR=.12;
		float fine_tips=smoothstep(.21,.84,tex.b);
		EMISSION=base*(vec3(.096,.122,.159)+vec3(.49,.318,.092)*fine_tips*scattering);
	}
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=threshold;
	ALBEDO=base;
	if(!deciduous) BACKLIGHT=base*vec3(.87,.92,.56)*(.74+1.43*scattering);
}
