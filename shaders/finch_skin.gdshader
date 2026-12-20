shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define FINCH_PORTRAIT
#include "res://shaders/skin_detail.gdshaderinc"

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D surface : filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_disable;

varying float sheen;

// Rest-space features in mm. A jittered centre per cell keeps each pore
// stationary through facial poses. Filter the height before it reaches
// the derivative normal, and fade freckles separately at game distances.
vec3 cell_variation(vec2 st) {
	vec3 p=fract(vec3(st.xyx)*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.xxy+p.yzz)*p.zyx);
}

vec2 follicle(vec2 p) {
	vec2 st=mat2(vec2(1.54,.63),vec2(-.48,1.72))*p;
	vec3 seed=cell_variation(floor(st));
	vec2 delta=fract(st)-.5-.63*(seed.xy-.5);
	float r2=dot(delta,delta);
	float core=exp(-r2*(38.+38.*seed.z));
	float rim=exp(-r2*22.);
	float footprint=length(fwidth(st));
	float weight=(.35+.65*seed.z)*(1.-smoothstep(.65,1.66,footprint));
	return vec2(.42*rim-core,core)*weight;
}

float lentigo(vec2 p) {
	vec2 st=mat2(vec2(.202,.077),vec2(-.09,.196))*p;
	vec3 seed=cell_variation(floor(st));
	vec2 v=fract(st)-.5-.64*(seed.xy-.5);
	float r2=dot(v,v);
	float width=dot(fwidth(st),fwidth(st));
	float radius=.008+.039*seed.y*seed.y;
	float mask=radius/(radius+width);
	return smoothstep(.61,.88,seed.z)*exp(-r2*2.35/(radius+width))*mask;
}

void fragment(){
	// Both charts travel with the vertices. Depth disambiguates the returned
	// lip and the exposed face even when their rest X and Y coincide.
	vec2 p=(UV2-vec2(.5,.4375))*vec2(200.,-320.);
	float d=(UV.y-.34)*235.;
	float x=abs(p.x);
	float y=p.y;
	float face=COLOR.a;
	float cavity=1.-COLOR.r;
	float eye=1.-smoothstep(.77,1.35,length(vec2((x-31.)/18.,y/10.)));
	float cheek=1.-smoothstep(.42,1.46,length(vec2((x-33.)/24.,(y+23.)/18.)));
	float nose=1.-smoothstep(.45,1.2,length(vec2(x/17.,(y+38.)/14.)));
	float brow=smoothstep(8.,14.,y)*(1.-smoothstep(22.,29.,y))*smoothstep(7.,15.,x);
	vec2 st=vec2(.502-.0081*p.x,.377-.00612*y);
	// Pick unpainted swatches around the lids and arches. The brows move
	// on their own bones and should leave no second arch during a reaction.
	float clean_orbit=smoothstep(4.,9.,x)*(1.-smoothstep(49.,58.,x))*smoothstep(-14.,-8.,y)*(1.-smoothstep(32.,43.,y));
	vec3 clear_tone=texture(pigment,vec2(st.x,.508-y*.0014)).rgb;
	vec3 chart=mix(texture(pigment,st).rgb,clear_tone,clean_orbit);
	vec3 grain=skin_grain(p,0.);
	vec3 detail=texture(detail_map,vec2(.5,.4375)+p*vec2(1.,-1.)/180.).rgb-vec3(128./255.);
	vec3 base=vec3(.395,.21,.171);
	vec3 paint=texture(skin,UV2).rgb;
	float safe=(1.-smoothstep(43.,61.,x))*(1.-smoothstep(47.,57.,-y))*(1.-smoothstep(41.,56.,y));
	float clear=max(clean_orbit,brow);
	vec3 colour=mix(base,paint,.34*safe*(1.-clear));
	colour=mix(colour,chart,safe*(.324-.252*max(clear,nose)));
	float freckles=face*(1.-smoothstep(5.,18.,abs(y+21.+.11*x)))*(1.-smoothstep(42.,59.,x));
	colour*=1.+grain.r*vec3(.58,.79,.91)*(.4+.12*freckles);
	colour*=1.+grain.g*.21;
	colour*=1.+freckles*detail.g*vec3(.81,.99,1.17);
	// Small melanin clusters cross the nose and break up over the
	// zygoma. The broad tint is kept independent of surface normal.
	float bridge=exp(-x*x*.0026-(y+20.)*(y+20.)*.008);
	float flecks=lentigo(p)+.73*lentigo(p*1.63+vec2(9.3,21.7));
	float forehead=smoothstep(22.,45.,y)*face;
	float scatter_mask=face*max(freckles,.72*cheek+.3*bridge+.37*forehead);
	colour*=1.-min(.89,flecks)*vec3(.63,.82,.89)*scatter_mask;
	colour*=1.-(.064*nose+.109*cheek+.091*bridge)*face;
	colour*=1.+(nose+cheek)*vec3(.021,-.012,-.015);
	float arch=y-11.45-5.96*sin(clamp((x-12.)*.051,0.,2.1))+3.*smoothstep(43.,53.,x);
	float feather=(1.-smoothstep(1.58,5.2,abs(arch+grain.g*2.2)))*smoothstep(10.,16.,x)*(1.-smoothstep(40.,53.,x));
	colour=mix(colour,vec3(.043,.027,.019),.73*feather);
	float orbit=(1.-smoothstep(11.,17.,abs(x-31.)));
	float rim=y-5.45+.026*(x-33.)*(x-33.);
	float trough=y+10.1-.024*(x-31.)*(x-31.);
	colour*=1.-orbit*(.26*(1.-smoothstep(.2,2.7,abs(rim)))+.12*(1.-smoothstep(.4,2.,abs(trough))));
	colour*=1.-vec3(.067,.141,.127)*eye;
	float lash_line=clamp((UV.x-.5)/.42,-1.,1.);
	float lash=pow(max(0.,lash_line),1.45);
	// The measured border follows the lashes through a blink.
	float lower_rim=max(0.,-lash_line);
	colour=mix(colour,vec3(.046,.022,.016),.88*lash);
	colour=mix(colour,vec3(.217,.104,.082),.76*lower_rim);
	float crease=8.43-.023*(x-33.)*(x-33.);
	// The brow casts a diffuse shadow onto the tarsal fold. Keep
	// this separate from the thin mobile lash margin.
	float socket=exp(-.0024*(x-29.)*(x-29.)-.016*(y-6.5)*(y-6.5));
	colour*=1.-vec3(.24,.30,.28)*socket;
	colour*=1.-orbit*.45*(1.-smoothstep(.12,2.04,abs(y-crease)));
	// The exposed alar surface and the recessed wall share projected
	// coordinates. Use the folded mesh depth to isolate the lining.
	float dx=(x-7.72)/4.18;
	float height=y+41.47+.12*(x-7.72)+1.37*dx*dx;
	float nostril=length(vec2(dx,height/2.14));
	float inside=(1.-smoothstep(137.4,141.5,d+.51*(x-7.35)))*(1.-smoothstep(.42,1.29,nostril));
	// A warm inner wall, with the apex of the aperture in shade.
	// Baked cavity shading already covers the alar fold.
	float roof=smoothstep(-2.05,.73,height);
	colour*=1.-inside*mix(vec3(.658,.705,.704),vec3(.884,.909,.915),roof);
	cavity*=1.-.49*nose;
	// The warm underside turns into the philtrum. Soften the sharp
	// boundary between cast shadow and the sunlit lower alar rim.
	float base_plane=exp(-.021*x*x-.091*(y+46.)*(y+46.));
	float wing=exp(-.022*(x-8.)*(x-8.)-.091*(y+43.)*(y+43.));
	colour*=1.+(.22*base_plane-.19*wing)*(1.-inside);
	float alar_x=x-15.55+.032*(y+38.)*(y+38.);
	float alar=exp(-alar_x*alar_x);
	colour*=1.-.23*alar*smoothstep(-44.,-39.,y)*(1.-smoothstep(-35.,-27.,y));
	// Taper the vermilion into the commissures and leave the internal lining dark.
	float lip_y=y+67.6;
	float taper=max(0.,1.-pow(x/21.7,2.24));
	float bow=1.-smoothstep(.33,6.,abs(x-5.15));
	float border=max(lip_y-(8.17+1.66*bow)*taper,-lip_y-12.34*taper);
	float lip=(1.-smoothstep(-.95,1.57,border))*(1.-smoothstep(18.,22.,x));
	float mouth=(1.-smoothstep(19.,24.,x))*(1.-smoothstep(8.,14.,abs(lip_y)));
	float wet=lip*smoothstep(1.,4.,-lip_y)*(1.-smoothstep(6.,10.,-lip_y));
	vec3 rose=mix(vec3(.246,.096,.079),vec3(.28,.096,.083),smoothstep(-1.,4.,-lip_y));
	// Narrow furrows diverge from the central tubercle. Filter
	// the ridges before they can alias in motion.
	float axis=p.x*(1.-.008*abs(lip_y))+.13*sin(.52*lip_y+.75*x);
	float wave=axis*5.4+1.64*sin(2.3*axis)+.7*sin(.34*axis);
	float flute=pow(.5+.5*cos(wave),4.)*(1.-smoothstep(1.3,4.1,fwidth(wave)));
	float pleat=lip*(flute-.23)*(.49+.51*wet);
	colour=mix(colour,rose*(1.+detail.b*1.42-.17*pleat)+wet*.004,lip);
	float seam=exp(-.75*(lip_y+.58)*(lip_y+.58))*smoothstep(8.,16.,x)*(1.-smoothstep(21.,24.,x));
	colour*=1.-.47*seam;
	float lining=(1.-smoothstep(125.4-.021*x*x,129.7-.021*x*x,d))*mouth;
	lining*=1.-smoothstep(2.,4.5,abs(lip_y));
	colour=mix(colour,vec3(.036,.005,.007),lining);
	float corner=length(vec2((x-20.8)/3.2,(lip_y+.37)/1.9));
	colour*=1.-.39*(1.-smoothstep(.2,1.24,corner));
	// A fine fold follows the lower margin and fades into the cheek.
	float crease_lower=y+9.72-.022*(x-31.)*(x-31.)-.058*(x-31.);
	float bag=exp(-.026*(crease_lower+1.8)*(crease_lower+1.8))*orbit;
	colour*=1.-vec3(.047,.087,.048)*bag;
	// A narrow wet shelf follows the moving lower rim.
	float shelf=exp(-68.*(lower_rim-.7)*(lower_rim-.7));
	colour+=vec3(.033,.024,.022)*shelf;
	float crease_amount=exp(-crease_lower*crease_lower*1.9);
	colour*=1.-orbit*(.17*crease_amount+.085*exp(-.075*crease_lower*crease_lower));
	colour+=orbit*.011*exp(-1.4*(crease_lower+1.1)*(crease_lower+1.1));
	colour*=1.+vec3(.113,.144,.132)*clamp(grain.b,-.39,.38);
	float ear=smoothstep(61.,72.,x)*(1.-smoothstep(36.,50.,abs(y+15.)));
	vec3 plain=mix(vec3(.432,.211,.162),vec3(.532,.232,.174),ear);
	colour=mix(plain,colour,face);
	// Keep pore contrast outside the central pigment swatch, especially
	// over the temple and jaw where the tangent detail tapers off.
	colour*=1.+.21*detail.r*(.47+.53*face);
	colour*=1.-.055*smoothstep(10.,34.,y)*face;
	// Dark roots stay underneath the swept-back cards, including in a reach.
	float roots=smoothstep(53.,71.,y+.009*x*x)*(1.-smoothstep(87.,124.,d));
	roots=max(roots,smoothstep(61.,77.,y+.005*x*x));
	colour=mix(colour,vec3(.059,.024,.014),roots);
	vec3 info=texture(surface,UV2).rgb;
	vec3 small=grain+vec3(.61,.77,.6)*(detail.r+lip*detail.b);
	// UV.x encodes the lash margin and is constant over most triangles.
	// The relief texture belongs to UV2. Build its frame from the deformed
	// position and that chart, never from the glTF primary tangent.
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec2 pores=follicle(p);
	float pore_zone=(.76+.27*cheek+.24*nose-.49*eye+1.02*forehead)*(1.-lip);
	colour*=1.-.47*pores.y*pore_zone*face;
	small.r+=1.06*pores.x*pore_zone-.55*pleat;
	colour*=1.+forehead*(.51*detail.r+.37*grain.b);
	colour*=1.+vec3(.007,.056,.069)*forehead;
	vec3 n=micro_relief(VERTEX,NORMAL,small,face*1.21);
	vec3 a=cross(dFdy(VERTEX),n);
	vec3 b=cross(n,dFdx(VERTEX));
	vec3 t=a*dFdx(UV2.x)+b*dFdy(UV2.x);
	vec3 v=a*dFdx(UV2.y)+b*dFdy(UV2.y);
	float scale=sign(dot(a,dFdx(VERTEX)))*inversesqrt(max(1.e-20,max(dot(t,t),dot(v,v))));
	vec2 relief_xy=texture(relief,UV2).rg*2.-1.;
	NORMAL=normalize(n+.315*face*scale*(t*relief_xy.x-v*relief_xy.y));
	float philtrum=exp(-x*x*.018-(y+52.)*(y+52.)*.028);
	float margin=max(lash,lower_rim);
	float inset=max(inside,lining);
	float ridge=exp(-x*x*.042)*smoothstep(-35.,-21.,y)*(1.-smoothstep(-7.,4.,y));
	colour=mix(colour,vec3(.171,.087,.066),.26*orbit*exp(-.086*crease_lower*crease_lower));
	ALBEDO=colour*vec3(.453,.519,.566)*(1.-.43*cavity);
	// Return a little sky irradiance to the unoccluded side planes.
	// AO is still modulated by scene lighting and falls to zero at night.
	AO=(1.-cavity*.19)*(1.-max(.19*inside,.56*lining)*face);
	float oil=.079*forehead+.119*nose+.055*ridge-.024*cheek+.113*lip+.089*wet-.079*pleat;
	oil+=.1*detail.r-.071*pores.y+.047*bag;
	ROUGHNESS=mix(.61,clamp(info.g+.076*grain.r-oil,.29,.73),face);
	ROUGHNESS=mix(ROUGHNESS,.84,face*max(inset,margin));
	sheen=(.48+.42*wet+.17*nose-.21*eye-.095*cheek-.17*philtrum+.078*forehead)*(1.-.91*max(inset,margin));
	sheen+=.116*shelf;
	SPECULAR=.25*sheen;
	translucency=clamp(.42+.14*ear+(.26*base_plane-.074*nose)*face-.06*lip*face-.21*cavity,0.,.55);
	SSS_STRENGTH=.096+.183*translucency;
}

void light(){
	float facing=dot(NORMAL,LIGHT);
	vec3 wrap=vec3(.38,.35,.32);
	vec3 diffuse=max(vec3(0.),(facing+wrap)/(1.+wrap));
	vec3 flux=LIGHT_COLOR*ATTENUATION/PI;
	DIFFUSE_LIGHT+=flux*mix(diffuse,vec3(.536,.51,.491)+.177*diffuse,translucency);
	float nh=clamp(dot(NORMAL,normalize(VIEW+LIGHT)),0.,1.);
	float gloss=1.-ROUGHNESS;
	float spec=.023*pow(nh,17.)+.147*gloss*pow(nh,48.+110.*gloss);
	SPECULAR_LIGHT+=flux*spec*sheen*smoothstep(-.15,.47,facing);
}
