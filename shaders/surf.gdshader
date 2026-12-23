shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float eerie=0.;
global uniform vec4 daylight;
#include "res://shaders/fractal.gdshaderinc"
varying vec3 world;
varying float breaker;
varying vec2 slope;

// Two trains of incoming swell. The rounded distance bends wave fronts at
// the headlands so adjacent strips agree on displacement at every corner.
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=world.xz;
	vec2 a=abs(p);
	float edge=max(a.x,a.y);
	// The wave envelope is exactly zero on both sides of the swell.
	breaker=0.;
	slope=vec2(0.);
	if(edge>170. && edge<365.){
		float r=edge+pow(max(0.,20.-abs(a.x-a.y)),2.)*.0125;
		float curl=sin(.225*p.x+.158*p.y+TIME*.22)+.39*sin(p.x*.54-p.y*.3+TIME*.48);
		float front=r*.85+TIME*1.54+curl;
		float cross_sea=r*.44+TIME*1.12+.52*sin(dot(p,vec2(-.095,.133)));
		float weight=smoothstep(170.,186.,edge)*(1.-smoothstep(258.,365.,edge));
		float peak=pow(.5+.5*sin(front),3.);
		breaker=weight*peak*(.77+.23*sin(cross_sea));
		float wind=dot(p,vec2(.58,1.28))+TIME*1.84;
		float h=(peak-.31)*.47+.141*sin(cross_sea)+.072*sin(wind);
		vec2 radial=normalize(sign(p)*smoothstep(vec2(edge-20.),vec2(edge),a));
		float steep=.599*cos(front)*pow(.5+.5*sin(front),2.)+.062*cos(cross_sea);
		slope=weight*(radial*steep+vec2(.042,.092)*cos(wind));
		VERTEX.y+=weight*h;
	}
	world.y=VERTEX.y;
}

void fragment(){
	vec2 p=world.xz;
	vec2 shore=normalize(p);
	float z=textureLod(depth_texture,SCREEN_UV,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 bed=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float path=max(0.,VERTEX.z-bed.z/bed.w);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	float depth=path*max(.065,eye.y);
	vec2 run=p+shore*TIME*.92;
	vec2 a=texture(ripples,run*vec2(.057,.129)).rg-.5;
	vec2 b=texture(ripples,p.yx*vec2(.103,.071)+vec2(.026,-.049)*TIME).gr-.5;
	vec2 chop=a+b;
	vec2 tilt=chop*.67-slope;
	vec3 n=normalize(vec3(tilt.x,1.,tilt.y));
	vec3 ray=reflect(-eye,n);
	float fresnel=pow(1.-max(0.,dot(n,eye)),4.);
	vec3 reflection=mix(vec3(.45,.56,.66),vec3(.13,.265,.39),smoothstep(.01,.68,ray.y));
	vec3 col=mix(vec3(.046,.19,.176),vec3(.009,.047,.071),smoothstep(.12,4.,depth));
	col=mix(col,reflection,.12+fresnel*.69);
	col+=vec3(1.,.81,.56)*daylight.w*1.65*pow(max(0.,dot(daylight.xyz,ray)),192.);
	// The depth buffer locates the actual waterline, including rocks and piles.
	float foam=0.;
	if(depth<4.8 || breaker>.47){
		float lacy=folds(run*.96+chop*.93+TIME*.054);
		float flecks=field(p*9.3+chop*1.41+TIME*.34);
		float swash=1.-smoothstep(.02,.37,depth+.19*(flecks-.5)+.33*(lacy-.54));
		float air=swash*.46+breaker*(.21+.41*(1.-smoothstep(.65,4.5,depth)));
		foam=smoothstep(.715,1.08,air+.695*lacy+.32*flecks)*smoothstep(.015,.26,air);
		foam*=.59+.41*smoothstep(.24,.69,lacy*.68+flecks*.32);
		col=mix(col,vec3(.72,.837,.82)*(.72+.38*flecks),foam);
	}
	col=mix(col,vec3(.413,.515,.611),1.-exp(-length(VERTEX)*.0047));
	col=mix(col,col*vec3(.095,.151,.214),eerie);
	ALBEDO=col;
	ALPHA=smoothstep(0.,.28,path)*clamp(.14+foam+fresnel+1.-exp(-path*.55),.19,1.);
}
