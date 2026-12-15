shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
#include "res://shaders/fractal.gdshaderinc"
uniform sampler2D granite : source_color, filter_linear_mipmap;
uniform sampler2D strata : hint_normal, filter_linear_mipmap;
global uniform vec4 daylight;
varying vec3 p;
varying vec3 slope;
void vertex(){
	p=VERTEX;
	slope=NORMAL;
}
void fragment(){
	vec3 n=normalize(slope);
	vec2 plane=p.x>283.?p.zy+vec2(p.x*.42,0.):p.xy+vec2(p.z*.36,0.);
	vec2 seam=plane*vec2(.048,.017);
	float fold=folds(seam);
	vec2 face_uv=vec2(plane.x+.32*plane.y,plane.y+fold*4.)/34.;
	vec3 rock=texture(granite,face_uv).rgb;
	vec2 r=texture(strata,face_uv).rg*2.-1.;
	float grain=texture(granite,plane/11.).g;
	vec3 lateral=normalize(cross(n,vec3(.001,1.,.001)));
	vec3 flank=normalize(n+(lateral*r.x+cross(n,lateral)*r.y)*.68);
	float shelf=clamp(.64*n.y+.36*flank.y,0.,1.);
	float line=p.y+39.*(fold-.5)+49.*shelf+23.*(grain-.17)-17.*abs(n.x*n.z);
	float snow=smoothstep(166.,183.,line)*smoothstep(.09,.53,shelf+fold*.22);
	float key=clamp(.19+.84*dot(flank,daylight.xyz),0.,1.)*daylight.w;
	vec3 stone=(.52+.94*rock.g+.77*grain)*mix(vec3(.055,.077,.12),vec3(.36,.316,.262),key);
	vec3 ice=mix(vec3(.283,.386,.54),vec3(1.05,1.,.94),key);
	float haze=clamp(.238+.39*(1.-smoothstep(52.,161.,p.y))+.00044*(length(VERTEX)-450.),.19,.76);
	ALBEDO=mix(mix(stone,ice,snow)*(.77+.4*fold),vec3(.387,.472,.591),haze);
}
