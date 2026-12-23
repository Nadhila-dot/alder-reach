shader_type spatial;
#include "res://shaders/fractal.gdshaderinc"
#include "res://shaders/distance.gdshaderinc"
#include "res://shaders/chassis_shadow.gdshaderinc"
varying float vanish;
uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D fracture : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D face : hint_normal, filter_linear_mipmap;
uniform sampler2D moss : source_color, filter_linear_mipmap;
uniform sampler2D fiber : hint_normal, filter_linear_mipmap;
varying vec3 p;
varying vec3 axis;
varying float wet_site;
varying float height_on_rock;
void vertex(){
	// Match the small stone batches in Forest. Sink the last few pixels
	// gradually so the tile cutoff is invisible.
	float size_m=length(MODEL_MATRIX[0].xyz);
	float distance_m=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float extent=mix(70.,161.,smoothstep(.65,1.75,size_m));
	vanish=smoothstep(.76*extent,extent,distance_m);
	if (size_m<.34) VERTEX*=1.-smoothstep(18.,27.,distance_m);
	else if(vanish>=1.) VERTEX=vec3(0.);
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	height_on_rock=VERTEX.y;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	// A minority of rocks receive live moss. Dry and sunlit rocks
	// retain the mineral colour even if the source scan included moss.
	vec3 base=MODEL_MATRIX[3].xyz;
	float chance=grain(floor(base.xz*7.5));
	float bank=1.-smoothstep(.3,3.7,base.y);
	wet_site=step(chance,.078+.102*bank);
}
void fragment(){
	if(vanish>0. && lod_sample(FRAGCOORD.xy)<vanish) discard;
	vec3 mineral=texture(rock,UV).rgb;
	vec3 relief=texture(face,UV).rgb;
	float dist=length(VERTEX);
	float stain=smoothstep(.0,.032,min(mineral.g-mineral.b,mineral.g-mineral.r*.83));
	float value=dot(mineral,vec3(.28,.56,.16));
	mineral=mix(mineral,value*vec3(1.07,1.,.91),stain*(.98-.43*wet_site));
	float damp=1.-smoothstep(.28,5.7,p.y);
	float detail=1.-smoothstep(4.,mix(16.,9.,driving_target.w),dist);
	// A single, oblique grain sample keeps the lichen and chipped edges
	// in view when the close three-axis normal detail falls away.
	vec2 bed=vec2(p.x-.58*p.z,p.y+.171*p.x-.103*p.z);
	vec3 chips=texture(grain_tex,bed*.61+p.xz*.28).rgb;
	float grain_field=field(p.xz*.56);
	float split=bed.y+.13*chips.g+.23*grain_field;
	float joint=(1.-smoothstep(.014,.086,abs(fract(split*1.64)-.5)))*smoothstep(.13,.72,1.-axis.y);
	float plane_grit=clamp(.47+4.73*chips.r,.49,1.64);
	float exposed=smoothstep(.21,.73,.58*axis.y+chips.g*1.64+.36*mineral.g+.07*damp);
	float crust=smoothstep(.58,.87,exposed*.64+chips.b*1.38+.12*wet_site);
	mineral=mix(mineral*vec3(.93,.97,1.04),vec3(.192,.183,.103)*(.58+value),.43*crust);
	mineral*=plane_grit*(1.-.36*joint);
	float gorge=(1.-smoothstep(5.,12.,abs(p.z+126.)))*smoothstep(39.,47.,p.x);
	float seep=0.;
	if(gorge>.0){
		seep=gorge*smoothstep(.19,.76,field(vec2(p.x+p.z,p.y*.27)*1.26)+.42*damp);
		float stratum=p.y+.14*p.z-.06*p.x+.23*grain_field;
		float cracks=1.-smoothstep(.013,.087,abs(fract(stratum*.73)-.5));
		mineral=mix(mineral,value*vec3(.82,.87,.92),gorge*.81);
		mineral*=1.-.34*cracks*gorge;
		mineral*=1.-.47*seep;
	}
	if(detail>0.){
		// Keep a consistent mineral scale across different sized boulders.
		vec3 weight=pow(abs(normalize(axis)),vec3(5.));
		weight/=max(.001,dot(weight,vec3(1.)));
		vec3 g=p*.94;
		vec3 grit=texture(grain_tex,g.zy).rgb*weight.x+texture(grain_tex,g.xz).rgb*weight.y+texture(grain_tex,g.xy).rgb*weight.z;
		vec2 cleft=texture(fracture,g.zy).rg*weight.x+texture(fracture,g.xz).rg*weight.y+texture(fracture,g.xy).rg*weight.z;
		float grit_value=dot(grit,vec3(.30,.55,.15));
		vec3 shale=mix(grit,grit_value*vec3(.98,1.,1.03),.78);
		vec3 base=mix(mineral,value*vec3(1.06,1.,.93),.41);
		base=mix(base,shale,.39)*clamp(.38+grit_value*4.6,.49,1.62);
		mineral=mix(mineral,base,detail);
		relief.xy+=(cleft-.5)*.97*detail;
		if (wet_site>.5) {
			vec2 plane=p.xz+p.y*vec2(.68,-.45);
			vec2 uv=plane*1.46;
			float cloud=field(plane*1.43);
			float cover=cloud*.53+field(plane*6.17)*.22+.29*axis.y+.12*damp-.17*axis.x;
			vec3 flora=texture(moss,uv).rgb;
			vec3 tufts=texture(fiber,uv).rgb;
			float cushion=smoothstep(.829,.973,cover+.12*(tufts.r-.5)+.26*flora.g);
			float fleck=smoothstep(.82,.95,cover+flora.g*.49+.073*relief.g);
			vec3 lichen=mix(mineral,vec3(.27,.255,.146)*(.46+mineral.r),fleck*.64);
			vec3 green=flora*vec3(.31,.44,.21)*(.68+.57*cloud);
			mineral=mix(mineral,mix(lichen,green,cushion),detail);
			relief=mix(relief,tufts,.73*cushion*detail);
		}
	}
	float contact=smoothstep(-.13,.51,height_on_rock);
	AO=.58+.42*contact;
	ALBEDO=mineral*mix(.61,1.,contact)*mix(1.,.52,1.-smoothstep(.0,.59,p.y))*chassis_light(p);
	NORMAL_MAP=relief;
	NORMAL_MAP_DEPTH=1.16;
	ROUGHNESS=.91-.21*damp-.29*seep;
	SPECULAR=.19;
}
