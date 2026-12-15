shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool drowned;
varying vec3 origin;
varying vec3 axis;
void vertex(){
	origin=VERTEX;
	axis=abs(NORMAL);
}
void fragment(){
	vec2 p=vec2(axis.x>.5 ? origin.z : origin.x,origin.y);
	vec2 st=p*vec2(.36,.68);
	float fleck=texture(grain,st*1.18).r;
	float damp=texture(grain,p*vec2(.065,.022)).g;
	float runoff=texture(grain,p*vec2(1.41,.053)).b;
	float tide=1.48+.26*damp+.12*runoff;
	vec2 q=abs(fract(p*vec2(2.7,1.36))-.5);
	float leaf=1.-smoothstep(.015,.085,abs(length(q*vec2(1.22,.81))-.28));
	float stem=1.-smoothstep(.01,.05,abs(q.x-.08*sin(q.y*6.28)));
	vec3 paper=drowned ? vec3(.064,.18,.18) : vec3(.325,.262,.164);
	float rot=smoothstep(.37,.63,damp*.68+.27*runoff+.15*fleck+.24*step(p.y,tide));
	vec3 dye=mix(paper,paper*vec3(.15,.36,.37),max(leaf,stem)*.73);
	ALBEDO=mix(dye,vec3(.032,.018,.013),rot)*(.44+.84*fleck);
	if(drowned){
		float film=sin(p.x*11.+TIME*.5+6.*runoff)+sin(p.y*5.+TIME*.27);
		EMISSION=vec3(.017,.074,.067)*smoothstep(1.28,1.98,film)*damp;
	}
	ROUGHNESS=.87-rot*.4;
}
