shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/fractal.gdshaderinc"
#include "res://shaders/chassis_shadow.gdshaderinc"
global uniform vec4 daylight;
global uniform bool driving_profile;

uniform sampler2D grass_ground : source_color, filter_linear_mipmap;
uniform sampler2D grass_ground_n : hint_normal, filter_linear_mipmap;
uniform sampler2D forest_ground_04 : source_color, filter_linear_mipmap;
uniform sampler2D forest_ground_04_n : hint_normal, filter_linear_mipmap;
uniform sampler2D stony_dirt_path : source_color, filter_linear_mipmap;
uniform sampler2D stony_dirt_path_n : hint_normal, filter_linear_mipmap;
uniform sampler2D rocky_trail : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rocky_trail_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_face_03 : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_face_03_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D aerial_grass_rock : source_color, filter_linear_mipmap;
uniform sampler2D shelter : filter_linear_mipmap, repeat_disable;
uniform sampler2D grass_path_3 : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_path_3_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D forest_leaves_03 : source_color, filter_linear_mipmap;
uniform sampler2D forest_leaves_03_n : hint_normal, filter_linear_mipmap;
varying vec3 pos;
varying vec3 up;

void vertex(){
	pos=VERTEX;
	up=NORMAL;
}

vec3 stone(sampler2D tex, vec3 w, vec3 p){
	return w.x*texture(tex,p.zy).rgb+w.y*texture(tex,p.xz).rgb+w.z*texture(tex,p.xy).rgb;
}

// Orient the three projections before blending. A vertical crack on a
// north-facing wall should stay vertical as the face turns toward the east.
vec3 stone_relief(vec3 w, vec3 p){
	vec2 x=texture(rock_face_03_n,p.zy).rg*2.-1.;
	vec2 y=texture(rock_face_03_n,p.xz).rg*2.-1.;
	vec2 z=texture(rock_face_03_n,p.xy).rg*2.-1.;
	return vec3(0.,-x.y,x.x)*w.x+vec3(y.x,0.,-y.y)*w.y+vec3(z.x,-z.y,0.)*w.z;
}

// Keep breakup in world metres through the near/far material blend.
// Coarser, dry islands form on the exposed side of the same rock beds.
vec3 bank_surface(vec3 soil,vec3 gravel,vec3 cover,float shade,float slope,float path){
	float bank=smoothstep(.016,.16,slope+.13*shade)*smoothstep(2.5,5.,path);
	float dry=smoothstep(.055,.245,cover.r+.32*cover.g-.087*shade);
	vec3 herbs=soil*mix(vec3(.47,.67,.61),vec3(1.27,1.13,.8),dry);
	float chips=smoothstep(.17,.36,cover.b+.12*slope+.41*gravel.r);
	return mix(soil,mix(herbs,gravel*vec3(.76,.71,.62),.64*chips),bank);
}

void fragment(){
	vec2 p=pos.xz;
	vec3 surf=normalize(up);
	float shade=texture(shelter,p/432.+.5).r;
	// Far terrain needs silhouette, slope and colour, not the rut solver.
	float range_m=length(VERTEX);
	vec3 distant_color=vec3(0.);
	if(range_m>39.){
		vec3 broad=texture(aerial_grass_rock,p/48.).rgb;
		float distant=smoothstep(196.,354.,length(p));
		vec3 fine=texture(aerial_grass_rock,p/5.2).rgb;
		float cliff=max(distant,smoothstep(.107+.05*COLOR.b,.39,1.-surf.y+fine.g*.16+broad.r*.084));
		vec3 field_col=texture(grass_ground,p/4.3).rgb*vec3(.83,1.02,.54);
		vec3 soil=texture(stony_dirt_path,p/3.35).rgb*vec3(1.06,.92,.73);
		float road=COLOR.r*10.+8.*(1.-smoothstep(14.,16.,abs(p.x-22.)))*(1.-smoothstep(3.,5.,abs(p.y+114.)));
		float scatter=field(p*.71);
		float track=1.-smoothstep(.12,.46,abs(road-.94+.16*(scatter-.5)));
		vec3 chips=texture(rocky_trail,p/3.6).rgb;
		soil=mix(soil,chips*vec3(.53,.46,.39),.51);
		soil*=mix(.63,1.1,scatter)*(1.-.53*track);
		field_col=mix(field_col,soil,1.-smoothstep(1.22,2.61,road+.76*(scatter-.5)));
		// Keep cliffs in metres all the way through the driving transition.
		// A single slanted projection collapsed along the northern bank.
		vec3 weights=pow(abs(surf),vec3(4.));
		weights/=dot(weights,vec3(1.));
		vec3 axis_uv=pos*vec3(.231,.284,.231);
		vec3 stone_col=vec3(0.);
		vec2 patch=texture(grass_ground_n,p/4.3).rg*2.-1.;
		vec3 relief=vec3(patch.x,.0,-patch.y)*.83;
		if(cliff>.0){
			stone_col=stone(rock_face_03,weights,axis_uv);
			relief=mix(relief,stone_relief(weights,axis_uv),cliff);
			float split=pos.y+pos.x*.15-pos.z*.096+fine.g*.6+field(p*.4)*.63;
			stone_col*=(.59+.4*scatter+.82*fine.r)*(1.-.26*(1.-smoothstep(.012,.105,abs(fract(split*.54)-.5)))*smoothstep(.28,.67,scatter));
		}
		NORMAL=normalize(mat3(VIEW_MATRIX)*(surf+relief-surf*dot(surf,relief)));
		field_col=mix(field_col,texture(forest_ground_04,p/3.15).rgb,max(shade,.54*COLOR.g)*smoothstep(.15,.32,COLOR.r));
		field_col=bank_surface(field_col,chips,fine,shade,1.-surf.y,road);
		field_col*=mix(vec3(.95,.97,.87),vec3(.23,.31,.38),shade);
		field_col*=mix(1.,.73+.47*field(p*.24),smoothstep(1.6,3.3,road));
		float snow=smoothstep(113.,137.,pos.y+broad.g*134.-(1.-surf.y)*64.-6.)*distant;
		vec3 result=mix(field_col,stone_col*vec3(1.08,1.12,1.19)*(1.-.59*shade),cliff)*(.71+broad.r*1.42);
		distant_color=mix(result,mix(result,vec3(.77,.84,.92),snow),distant);
		ALBEDO=distant_color;
		EMISSION=vec3(.037,.055,.094)*distant;
		ROUGHNESS=.94;
		SPECULAR=.11;
	}
	if (range_m<55.){
	vec3 w=pow(abs(surf),vec3(4.0));
	w/=dot(w,vec3(1.0));
	vec3 macro=texture(aerial_grass_rock,p/48.0).rgb;
	vec3 micro=texture(aerial_grass_rock,p/5.2).rgb;
	float variation=clamp(macro.g*3.8+micro.r*.7,0.0,1.0);
	float slope=1.0-surf.y;
	// Broken soil and low ground cover cling to the graded banks. Reserve
	// bare rock for exposed ribs, steep cuts and the high divide.
	float rock_start=.098+.049*COLOR.b+.04*field(p*.61);
	float cliff=smoothstep(rock_start,.39,slope+micro.g*.16+macro.r*.084);
	float roots=COLOR.b;
	float woodland=smoothstep(.14,.71,roots+.38*(micro.r-.13)+.24*(field(p*2.4)-.5));
	float canopy=max(max(woodland,.92*shade),smoothstep(.32,.89,COLOR.g+.14-variation*.27));
	float road=10.*COLOR.r+8.*(1.-smoothstep(14.,16.,abs(p.x-22.)))*(1.-smoothstep(3.,5.,abs(p.y+114.)));
	float gravel_noise=mix(field(p*4.3),micro.r*2.8,.27);
	// Beyond 4.3 m even the minimum possible verge is outside the
	// trail. Keep the full rut solver through the entire blend.
	float wander=road<4.3 ? field(p*.71) : .5;
	float cuts=road-.94+.16*(wander-.5)+.14*(gravel_noise-.5);
	float track=1.-smoothstep(.08,.41,abs(cuts));
	float verge=road+(micro.g-.11)*5.9+(macro.r-.14)*2.7+(gravel_noise-.5)*1.14;
	float bed=1.-smoothstep(1.31,2.64,verge);
	float wet=1.-smoothstep(.07,.7,pos.y+micro.r*.3);
	float shore=1.-smoothstep(.25,1.35,pos.y+macro.r*2.0);
	vec3 meadow=texture(grass_ground,p/4.3).rgb*mix(vec3(.49,.99,.43),vec3(1.07,1.27,.72),variation);
	meadow*=.78+micro.g*1.9;
	vec3 litter=texture(forest_ground_04,p/3.15).rgb;
	float leaves=smoothstep(.38,.85,macro.g*2.2+micro.r*1.93+.21*COLOR.g+.31*roots);
	litter=mix(litter,texture(forest_leaves_03,p/2.15).rgb,leaves);
	vec3 col=mix(meadow*.79,litter*(.94-.24*roots),canopy);
	vec3 n=mix(texture(grass_ground_n,p/4.3).rgb,texture(forest_ground_04_n,p/3.15).rgb,canopy);
	vec3 gravel=texture(rocky_trail,p/3.6).rgb;
	n=mix(n,texture(forest_leaves_03_n,p/2.15).rgb,leaves*canopy);
	// Evaluate the seven trail taps only where they affect the surface.
	vec2 trail_uv=mat2(vec2(.83,.55),vec2(-.55,.83))*p/4.25;
	vec2 path_dx=dFdx(trail_uv),path_dy=dFdy(trail_uv);
	vec2 dx=dFdx(p),dy=dFdy(p);
	float rubble=0.;
	if(bed>0. || shore>0.){
		float rut=clamp(.12+variation*.32+micro.g*.5,0.,1.);
		float loam=0.;
		if(bed>0.){
			vec3 dirt=textureGrad(stony_dirt_path,p/3.35,dx/3.35,dy/3.35).rgb;
			vec3 soil=mix(dirt*vec3(2.27,2.14,1.92),gravel*vec3(1.04,.92,.77),rut);
			loam=smoothstep(.15,.71,micro.g*1.85+macro.r*1.82+track*.16);
			soil=mix(soil,textureGrad(grass_path_3,trail_uv,path_dx,path_dy).rgb*vec3(1.36,1.04,.84),loam);
			rubble=smoothstep(.41,.71,gravel_noise+.15*(wander-.5));
			soil=mix(soil,textureGrad(rocky_trail,p*.58,dx*.58,dy*.58).rgb*vec3(.91,.77,.62),rubble*.74);
			soil*=mix(.38,.82,variation)*(1.-.51*track)*(.64+gravel_noise*.67);
			soil*=1.-.26*(1.-smoothstep(.008,.063,abs(abs(cuts)-.118)));
			soil=mix(soil,litter,smoothstep(1.25,2.72,verge)*leaves*.73);
			float median=(1.-smoothstep(.0,.48,road))*(.23+micro.g*1.29);
			col=mix(col,soil,bed*(1.-median));
		}
		float strand=smoothstep(167.,183.,max(abs(p.x),abs(p.y)))*shore;
		col=mix(col,gravel*.56,shore);
		col=mix(col,gravel*vec3(1.24,1.05,.82)+vec3(.055,.041,.028),strand);
		n=mix(n,mix(textureGrad(stony_dirt_path_n,p/3.35,dx/3.35,dy/3.35).rgb,textureGrad(rocky_trail_n,p/3.6,dx/3.6,dy/3.6).rgb,rut),max(bed,shore));
		if(bed>0.){
			n=mix(n,textureGrad(grass_path_3_n,trail_uv,path_dx,path_dy).rgb,loam*bed);
			n=mix(n,textureGrad(rocky_trail_n,p*.58,dx*.58,dy*.58).rgb,rubble*bed*.64);
		}
	}
	float far=smoothstep(196.,354.,length(p));
	vec3 crag_uv=pos*vec3(.231,.284,.231);
	vec3 rock=vec3(0.);
	vec3 ledge_n=vec3(0.);
	float close_detail=1.-smoothstep(5.,driving_profile ? 10. : 16.,range_m);
	float runoff=field(p*.72+micro.rr)*.59+gravel_noise*.41;
	float edge=smoothstep(.22,.56,runoff)*smoothstep(.94,2.28,verge);
	col=mix(col,litter*(.63+macro.g),edge*(1.-cliff)*.36);
	if(cliff>.0 || far>.0){
		rock=stone(rock_face_03,w,crag_uv);
		ledge_n=stone_relief(w,crag_uv);
		float bedding=pos.y+pos.x*.15-pos.z*.096+micro.g*.6+field(p*.4)*.63;
		float seam=abs(fract(bedding*.54)-.5);
		float split=(1.-smoothstep(.0,.095,seam))*smoothstep(.16,.42,runoff);
		rock*=.57+.57*runoff-.34*split;
		ledge_n+=surf.y*vec3(0.,.32*split,0.);
	}
	if(close_detail>0.){
		// Loose, water-sorted stones below the high water mark.
		float shingle=(1.-smoothstep(.77,2.18,pos.y+micro.r*1.4))*(1.-bed)*close_detail;
		if(shingle>0.){
			vec2 bar=p*.86+vec2(.37,-.12);
			col=mix(col,texture(rocky_trail,bar).rgb*vec3(.47,.52,.56)*(.58+.79*runoff),shingle*.92);
			n=mix(n,texture(rocky_trail_n,bar).rgb,shingle);
			cliff*=1.-shingle*(1.-smoothstep(.17,.36,slope));
		}
		if(cliff>.001){
			vec3 grit=pos*.67+vec3(.18,.31,.55);
			vec3 chips=stone(rock_face_03,w,grit);
			rock*=mix(vec3(1.),clamp(.33+chips*4.3,vec3(.35),vec3(1.68)),close_detail);
			ledge_n+=stone_relief(w,grit)*(.83*close_detail);
		}
	}
	if(cliff>0. || far>0.){
		rock=mix(rock,vec3(dot(rock,vec3(.33))),.65);
		rock*=vec3(1.03,1.13,1.24)*(.65+macro.r*1.51);
		float sediment=smoothstep(.24,.72,runoff+.15*roots)*(1.-smoothstep(.23,.55,slope));
		rock=mix(rock,litter*.73,sediment*.74);
		float moss=smoothstep(.45,.7,variation*.38+canopy*.2+gravel_noise*.32+.13*shade+.1*wet)*cliff*(1.-far);
		rock=mix(rock,meadow*vec3(.82,.81,.68),moss*.59);
	}
	col=bank_surface(col,gravel,micro,shade,slope,road);
	col=mix(col,rock,max(cliff,far));
	float snow=smoothstep(113.,137.,pos.y+variation*38.-slope*64.-13.*(1.+ledge_n.r)+gravel_noise*16.)*far;
	col*=mix(vec3(1.),vec3(.64,.72,.88),far);
	col=mix(col,vec3(.84,.93,1.)*(.68+variation*.38),snow);
	vec3 tangent=normalize(cross(surf,vec3(0.,0.,1.)));
	vec3 bitangent=normalize(cross(surf,tangent));
	vec2 detail=(n.xy*2.-1.)*.9;
	// Fill the deepest patches first. Water masks respond to gravel and rut
	// depth separately, leaving fragmented, polished edges outside the pool.
	float damp=0.,pool=0.,furrow=0.;
	if(bed>0.){
		float low=field(p*.91)+.36*(field(p*.28)-.5);
		// Compacted, damp gravel at the two abutments. Drain higher, sloping ground.
		float crossing=1.-smoothstep(.6,8.7,abs(abs(p.x-22.)-16.));
		float approach=crossing*(1.-smoothstep(1.9,3.2,abs(p.y+114.)))*bed;
		low+=.16*approach-.25*smoothstep(.01,.11,slope);
		float hollow=low+.235*track+.27*(gravel_noise-.5)-.13*rubble-.23*abs(cuts)
			+.22*(field(p*13.)-.5)+.31*(field(p*.39+16.)-.5);
		float ridge=field(p*18.2)*.71+field(p*7.3)*.29;
		float strips=smoothstep(.045,.33,abs(fract(cuts*12.+.53*gravel_noise)-.5))*(1.-smoothstep(.08,.37,abs(cuts)));
		col*=1.-.26*bed*strips*ridge;
		damp=smoothstep(.23,.74,hollow+.064*approach)*bed;
		float washed=approach*(1.-smoothstep(.29,.71,abs(cuts)))*smoothstep(.19,.62,ridge);
		col=mix(col,gravel*.47,washed*.48);
		pool=smoothstep(.735,.842,hollow)*bed;
		furrow=(.058*track+.013*strips+.018*ridge)*bed;
	}
	vec3 relief=mix((tangent*detail.x+bitangent*detail.y)*(1.+.65*bed),ledge_n*1.18,max(cliff,far));
	vec3 face=normalize(surf+relief-surf*dot(surf,relief));
	vec3 terrain_dx=dFdx(pos),terrain_dy=dFdy(pos);
	vec3 run_x=cross(terrain_dy,surf),run_y=cross(surf,terrain_dx);
	float det=dot(terrain_dx,run_x);
	vec3 bump=(run_x*dFdx(furrow)+run_y*dFdy(furrow))*sign(det)/max(abs(det),.00001);
	face=normalize(face+clamp(bump,vec3(-.53),vec3(.53))*(1.-smoothstep(7.,27.,length(VERTEX))));
	face=normalize(mix(face,vec3(detail.x*.032,1.,detail.y*.032),pool));
	NORMAL=normalize(mat3(VIEW_MATRIX)*face);
	float dapple=shade*(.77+.24*gravel_noise+.12*micro.r);
	vec3 contact=mix(vec3(1.),vec3(.46,.56,.59),dapple);
	contact*=1.-.31*shade*smoothstep(22.,47.,range_m);
	ALBEDO=col*contact*mix(1.,.42,wet)*(1.-damp*.49)*chassis_light(pos);
	ROUGHNESS=mix(.93-.48*wet-.31*damp,.29,pool);
	SPECULAR=mix(.18,.32,pool);
	AO=1.-.21*track*bed-.1*cliff-.27*roots*roots;
	EMISSION=vec3(0.);
	if(pool>0.){
		vec3 view=mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 ray=reflect(-view,face);
		float facing=daylight.w*pow(max(dot(ray,daylight.xyz),0.),20.);
		float sheen=pow(1.-max(dot(view,face),0.),3.);
		EMISSION=pool*(.014+.076*sheen)*mix(vec3(.25,.32,.44),vec3(1.68,1.19,.69),facing);
	}
	EMISSION+=vec3(.037,.055,.094)*far;
	ALBEDO=mix(ALBEDO,distant_color,smoothstep(39.,55.,range_m));
	}
}
