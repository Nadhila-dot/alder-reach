shader_type spatial;
#include "res://shaders/fractal.gdshaderinc"
#include "res://shaders/chassis_shadow.gdshaderinc"
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D fibre : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D weathering : filter_linear_mipmap_anisotropic;
uniform vec3 stain : source_color;
uniform bool boards=false;
uniform bool upright=false;
varying vec3 world;
varying vec3 direction;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	direction=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	vec2 p=world.xz;
	vec3 n=normalize(direction);
	vec3 axis=boards?vec3(0.,0.,1.):(upright?vec3(0.,1.,0.):vec3(1.,0.,0.));
	vec3 crossgrain=cross(n,axis);
	bool endgrain=dot(crossgrain,crossgrain)<.18;
	if(endgrain)crossgrain=abs(n.x)>.7?vec3(0.,0.,1.):vec3(1.,0.,0.);
	crossgrain=normalize(crossgrain);
	vec3 longitudinal=cross(crossgrain,n);
	float panel=(p.x-5.68)/.32;
	float edge=abs(fract(panel)-.5);
	float offset=boards?floor(panel):floor(p.x*.375-.25)+floor(world.y*2.)*7.;
	if(upright)offset=floor(p.x+.45)+floor(p.y+.45);
	float random=grain(vec2(offset,13.));
	// Stable axis projection across bevels and timber joints.
	vec2 uv=boards?vec2(p.x,p.y):vec2(world.y+world.z,p.x);
	if(upright)uv=vec2(p.x+p.y,world.y);
	if(endgrain)uv=vec2(dot(world,crossgrain),dot(world,longitudinal));
	uv=uv*vec2(1.64,.77)+vec2(random,grain(vec2(3.,offset)));
	vec3 albedo=texture(wood,uv).rgb;
	vec2 bump=texture(fibre,uv).rg*2.-1.;
	vec2 ar=texture(weathering,uv).rg;
	float wear=field(p*.79+world.yy*.28);
	float rain=0.;
	vec3 base=albedo*mix(stain*4.05,vec3(1.06,1.04,.96),wear*.67);
	if(boards){
		float lane=abs(abs(p.y+114.)-.94+.14*(wear-.5));
		float wheel=1.-smoothstep(.09,.39,lane);
		float crack=smoothstep(.399,.501,edge);
		float splash=folds(p*vec2(1.64,3.1));
		float wet=wear*.51+.47*splash+.16*wheel-.19*crack-.16*albedo.r;
		rain=smoothstep(.51,.72,wet)*smoothstep(.57,.99,n.y);
		float verge=smoothstep(2.02,2.81,abs(p.y+114.));
		base*=mix(.68,1.19,random)*(1.-.52*crack)*(1.-.27*wheel-.31*verge);
		base*=mix(.63,1.07,splash)*(1.-.47*rain);
		base*=chassis_light(world);
	}else{
		base*=mix(.39,1.11,smoothstep(1.84,3.4,world.y+.34*wear));
		if(upright)base*=.77+.31*random;
	}
	vec3 normal=normalize(n+(crossgrain*bump.x-longitudinal*bump.y)*(.73-.61*rain));
	NORMAL=mat3(VIEW_MATRIX)*normal;
	AO=ar.x;
	ALBEDO=base;
	ROUGHNESS=mix(.29+.6*ar.y,.29,rain);
	SPECULAR=mix(.24,.36,rain);
}
