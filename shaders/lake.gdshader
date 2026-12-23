shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float eerie=0.;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D surface : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap;
global uniform vec4 daylight;
global uniform bool driving_profile;
global uniform bool low_spec;
#include "res://shaders/fractal.gdshaderinc"
varying float river;
varying float crest;
varying float splash;

vec2 drift(vec2 p){
	return mix(vec2(0.,1.),vec2(-1.,.06),smoothstep(23.,37.,p.x));
}
varying vec3 pos;

float turbulence(vec2 p){
	vec2 run=p-drift(p)*TIME*1.68;
	float ridge=field(p*.65+.36*field(run*1.3));
	float roll=folds(run*vec2(1.55,1.19)+vec2(0.,ridge));
	return smoothstep(.35,.92,.52*ridge+.58*roll);
}
varying vec2 tilt;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=pos.xz;
	river=(1.-smoothstep(-110.,-81.,p.y))*smoothstep(-170.,-146.,p.y);
	crest=0.;
	tilt=vec2(0.);
	float motion=1.-smoothstep(44.,70.,distance(pos,CAMERA_POSITION_WORLD));
	if(river>0. && motion>0.){
		crest=turbulence(p);
		if (!low_spec) tilt=vec2(crest-turbulence(p+vec2(.123,0.)),crest-turbulence(p+vec2(0.,.123)))*2.51*motion;
		crest*=motion;
	}
	splash=1.-smoothstep(.7,4.6,length((p-vec2(45.6,-126.))*vec2(1.,.66)));
	float swell=.021*sin(pos.x*1.3+pos.z+TIME*1.6)+.012*cos(pos.z*2.4+TIME);
	if(river>0.){
		vec2 run=p-drift(p)*TIME*1.68;
		float broken=-.108+.39*crest+.049*field(run*6.)+.26*splash*crest;
		swell=mix(swell,broken,river);
	}
	VERTEX.y+=swell;
	pos.y=VERTEX.y;
}

float view_distance(vec2 uv,mat4 inv){
	float z=textureLod(depth_texture,uv,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	return -(inv[2].z*z+inv[3].z)/(inv[2].w*z+inv[3].w);
}

void fragment(){
	float depth=max(0.,VERTEX.z+view_distance(SCREEN_UV,INV_PROJECTION_MATRIX));
	vec2 p=pos.xz;
	vec2 wave=texture(ripples,p*vec2(.023,.17)+TIME*vec2(.012,.023)).rg;
	wave+=texture(ripples,p.yx*vec2(.075,.035)+TIME*vec2(.015,-.008)).gr;
	wave-=1.;
	float inlet=river;
	float swell=.5;
	float lace=.5+wave.x*.34;
	float bubbles=.0;
	// Compute gradients before the river branch for the ripples at its mouth.
	vec2 flow_uv=p*vec2(.33,.74)-TIME*vec2(.035,.197);
	vec2 flow_dx=dFdx(flow_uv),flow_dy=dFdy(flow_uv);
	vec2 current=p+vec2(.09,.18)*sin(p.yx*2.76+p*1.12+TIME*.58);
	current+=.026*sin(p.yx*7.4-p.xy*5.88+TIME);
	vec2 chop_uv=current*vec2(.082,.146)-TIME*vec2(.019,.023);
	vec2 chop_dx=dFdx(chop_uv),chop_dy=dFdy(chop_uv);
	if (inlet>.0) {
		vec2 flow=textureGrad(ripples,flow_uv,flow_dx,flow_dy).rg-.5;
		vec2 chop=textureGrad(ripples,chop_uv,chop_dx,chop_dy).rg-.5;
		vec2 run=p-drift(p)*(TIME*1.68);
		swell=folds(run*vec2(1.26,.63)+chop*.25);
		lace=folds(run*vec2(4.,2.1)+swell*1.65+flow*.5);
		bubbles=field(current*26.+TIME*2.2);
		wave+=inlet*(flow*1.5+chop*1.62+vec2(swell-.5,lace-.5)*1.63);
	}
	vec3 facing=normalize(vec3(tilt.x,1.,tilt.y));
	vec3 normal=normalize(mix(vec3(0.,1.,0.),facing,inlet*.66)+vec3(wave.x*.27,0.,wave.y*.34));
	vec3 view=mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 ray=reflect(-view,normal);
	float fresnel=pow(1.-clamp(dot(normal,view),0.,1.),3.);
	vec3 reflect_color=mix(vec3(.27,.32,.34),vec3(.77,.63,.52),pow(max(0.,dot(ray,daylight.xyz)),6.));
	// Trace a reflection through the opaque depth buffer, with a sky fallback
	// outside the screen. Smaller steps near the bank keep the shore attached.
	vec3 dir=mat3(VIEW_MATRIX)*ray;
	// Projection is linear in the ray parameter. Reuse the two clip-space
	// endpoints for the march and binary search, including off-axis lenses.
	vec3 origin_clip=(PROJECTION_MATRIX*vec4(VERTEX,1.)).xyw;
	vec3 delta_clip=(PROJECTION_MATRIX*vec4(dir,0.)).xyw;
	float step_size=driving_profile ? 1.47 : .95;
	float t=.48;
	int samples=low_spec ? 5 : (driving_profile ? 8 : 13);
	for(int i=0;i<samples;i++){
		vec3 clip=origin_clip+delta_clip*t;
		vec2 uv=clip.xy/clip.z*.5+.5;
		if(uv.x<0.||uv.x>1.||uv.y<0.||uv.y>1.||clip.z<.1)break;
		float excess=-(VERTEX.z+dir.z*t)-view_distance(uv,INV_PROJECTION_MATRIX);
		if(excess>0.){
			if(excess<3.0*step_size+1.){
				float lo=t-step_size,hi=t;
				int refinements=low_spec ? 1 : (driving_profile ? 2 : 4);
				for(int j=0;j<refinements;j++){
					float mid=(lo+hi)*.5;
					clip=origin_clip+delta_clip*mid;
					uv=clip.xy/clip.z*.5+.5;
					if(-(VERTEX.z+dir.z*mid)>view_distance(uv,INV_PROJECTION_MATRIX))hi=mid;
					else lo=mid;
				}
				float edge=min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y));
				reflect_color=mix(reflect_color,textureLod(surface,uv,0.).rgb,smoothstep(0.,.08,edge));
			}
			break;
		}
		step_size*=driving_profile ? 1.56 : 1.17;
		t+=step_size;
	}
	vec3 lake=mix(vec3(.041,.064,.058),vec3(.012,.032,.039),smoothstep(.0,5.5,depth));
	// Reproject a perturbed underwater ray. Reject a refracted tap when
	// it lands on a bridge rail, a rock in front or outside the viewport.
	if(depth<5.) {
		vec2 bend=(mat3(VIEW_MATRIX)*vec3(normal.x,0.,normal.z)).xy;
		vec2 uv=SCREEN_UV-bend*min(1.7,depth)*.21/max(1.,-VERTEX.z);
		if(any(lessThan(uv,vec2(.001)))||any(greaterThan(uv,vec2(.999)))||view_distance(uv,INV_PROJECTION_MATRIX)+VERTEX.z<=.01)uv=SCREEN_UV;
		vec3 bed=textureLod(surface,uv,0.).rgb;
		vec3 transmittance=exp(-vec3(1.31,.72,.63)*depth);
		lake=mix(lake,bed*(.91+.29*smoothstep(.65,.84,lace)),transmittance);
	}
	vec3 col=mix(lake,reflect_color,clamp(.038+.51*fresnel,.04,.61));
	float glint=daylight.w*pow(max(0.,dot(daylight.xyz,ray)),315.)*1.38;
	glint+=daylight.w*pow(max(0.,dot(daylight.xyz,ray)),63.)*.94*smoothstep(.35,.78,lace+.32*wave.y);
	float depth_edge=1.-smoothstep(.0,.93,depth);
	float air=.52*crest+.28*lace+.19*swell+.15*bubbles+.28*depth_edge+.38*splash;
	float foam=smoothstep(.622,.877,air)*inlet;
	foam=max(foam,(1.-smoothstep(.02,.29,depth))*smoothstep(.43,.84,lace+.24*bubbles)*inlet);
	float streak=smoothstep(.55,.742,.57*lace+.22*bubbles+.24*crest)*inlet;
	float light=clamp(.7*normal.y+.36*normal.x-.17*normal.z,.18,1.);
	col=mix(col,vec3(.042,.069,.084)*light,inlet*.49);
	vec3 white=mix(vec3(.16,.224,.263),vec3(1.17,1.12,.95),light*lace);
	col=mix(col,white,clamp(.83*foam+.52*streak,0.,1.));
	float shadow=inlet*(1.-smoothstep(2.7,4.39,abs(p.y+111.)));
	col+=vec3(1.,.81,.47)*glint*(1.-inlet*.78);
	col*=1.-.67*shadow;
	col+=inlet*(1.-shadow)*smoothstep(.76,.88,normal.x*.49+normal.y*.79+lace*.12)
		*vec3(.32,.214,.105)*(.15+.86*foam);
	vec3 lake_color=mix(col,vec3(.44,.46,.51),1.-exp(-length(VERTEX)*.00145));
	if(eerie>0.){
		lake_color=mix(lake_color,mix(col*vec3(.17,.25,.34),vec3(.062,.107,.146),1.-exp(-length(VERTEX)*.025)),eerie);
	}
	ALBEDO=lake_color;
	ALPHA=clamp(1.-exp(-depth*.88)+.08+fresnel+foam,.13,1.);
}
