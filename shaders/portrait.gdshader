shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/skin_detail.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D surface : filter_linear_mipmap, repeat_disable;
void fragment() {
	vec3 info=texture(surface,UV).rgb;
	float face=smoothstep(.01,.46,UV2.x);
	vec2 p=(UV-vec2(.5,.4375))*vec2(200.,-320.);
	float a=abs(p.x);
	vec3 grain=skin_grain(p,1.);
	float chin=1.-smoothstep(-75.,-52.,p.y-.006*a*a+grain.r*12.);
	float moustache=1.-smoothstep(.59,1.1,length(vec2((a-11.)/14.,(p.y+57.)/6.)));
	float lip=1.-smoothstep(.61,1.,length(vec2(p.x/23.,(p.y+67.)/9.)));
	float beard=max(chin,moustache)*(1.-lip)*(1.-smoothstep(62.,82.,a));
	vec3 whiskers=swatch(p*vec2(1.,-1.)/42.+vec2(.15,.28),vec2(1.));
	vec3 base=texture(skin,UV).rgb;
	base*=1.+grain*.63+whiskers*.97*beard;
	base*=mix(vec3(1.),vec3(.91,.86,.81),beard);
	base*=1.-.64*alar_occlusion(p);
	base*=skin_planes(p);
	// Broken edge at the tight temple taper. Keep the nose notch clear.
	float line=59.-.0053*a*a+2.5*sin(.21*p.x)+grain.g*11.;
	base*=mix(vec3(1.),vec3(.23,.21,.2),smoothstep(line-3.,line+13.,p.y));
	float crease=p.y-11.7+.016*(a-33.)*(a-33.);
	float orbit=smoothstep(11.,24.,a)*(1.-smoothstep(45.,53.,a));
	base*=1.-.41*orbit*(1.-smoothstep(.33,2.72,abs(crease)));
	base=mix(base,vec3(.12,.054,.035),brow_falloff(p)*.23);
	// Round the inner ends where the hair thins into the glabella.
	float arch=smoothstep(12.,18.,p.y)*(1.-smoothstep(24.,31.,p.y));
	float thinning=(1.-smoothstep(8.,21.,a))+.34*smoothstep(42.,57.,a);
	base=mix(base,texture(skin,UV-vec2(.0,.05)).rgb,arch*thinning*.65);
	float flank=1.-smoothstep(.12,1.1,length(vec2((a-37.)/22.,(p.y+24.)/14.)));
	base*=1.+vec3(.068,-.025,-.053)*flank;
	// The damp inner margin follows the lower lip loop as the jaw rotates.
	float edge = 1.-smoothstep(.43,2.02,abs(p.y+66.49-.67*sin(a*.263)));
	base*=mix(vec3(1.),vec3(.81,.76,.73)*(1.-.68*edge),lip);
	NORMAL=micro_relief(VERTEX,NORMAL,grain,face);
	ALBEDO=mix(vec3(.175,.077,.044),base,face)*COLOR.rgb;
	AO=mix(.82,info.r,face);
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.28*face;
	ROUGHNESS=mix(.62,clamp(info.g+.095*beard+.22*lip+grain.r*.18,.45,.78),face);
	// Separate the warm alar rim from the crease. Leave the inner
	// mouth, beard and temple taper out of this thin-skin response.
	float cartilage=1.-smoothstep(.43,1.21,length(vec2(a/19.,(p.y+40.)/10.)));
	translucency=face*(.062*(1.-beard)+.37*cartilage*(1.-alar_occlusion(p)));
	SSS_STRENGTH=.118+.16*translucency;
	float roots=1.-smoothstep(.14,.67,COLOR.r);
	SPECULAR=mix(.29,.025,roots);
	ROUGHNESS=mix(ROUGHNESS,.92,roots);
	if (!FRONT_FACING) NORMAL=-NORMAL;
}
