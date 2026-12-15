shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/fractal.gdshaderinc"
uniform float seed;
uniform vec2 flow; // lip width in metres, vertical impact velocity in m/s

void vertex(){
	VERTEX.x+=.038*sin(UV.x*6.+TIME*3.8-UV.y*9.+seed)*UV.y;
	VERTEX.z+=.056*sin(UV.y*17.-TIME*6.+UV.x*8.)*UV.y;
}
void fragment(){
	// UV.y is elapsed flight as a fraction of the drop. Sample turbulence
	// in seconds so rivulets stretch as they accelerate past each ledge.
	float age=UV.y*flow.y/9.8;
	float x=UV.x*flow.x+seed;
	float plume=smoothstep(.34,.96,UV.y);
	float path=field(vec2(x*1.37,UV.y*.86+seed));
	vec2 q=vec2(x,age-TIME);
	float run=folds(q*vec2(1.87,2.26)+path*.49);
	q.x+=(run-.5)*(.21+.51*plume);
	float jet=folds(q*vec2(7.2,3.4)+.56*run);
	float mist=folds(q*vec2(16.,19.)+jet*1.94);
	float split=field(vec2(x*4.13,seed+.56*UV.y+run*.24));
	float air=.27*run+.31*jet+.23*mist+.19*split;
	float bubbles=smoothstep(.36,.68,air+.06*plume);
	float fringe=abs(UV.x-.5)*2.+.56*(.5-run)+.61*(.5-mist);
	float channel=smoothstep(.12,.84,path+.31*split+.15*run);
	float volume=mix(channel,.86,plume)*smoothstep(.29,.62,air+.07*plume);
	vec3 whitening=mix(vec3(.083,.155,.165),vec3(.69,.79,.82),bubbles);
	vec3 n=normalize(NORMAL*sign(dot(NORMAL,VIEW)));
	NORMAL=normalize(n+vec3(.68*(jet-.5),.43*(run-.3),.53*(mist-.5)));
	ALBEDO=whitening*(.62+.32*plume);
	ROUGHNESS=mix(.23,.78,bubbles);
	SPECULAR=.23;
	// Aerated water scatters light forward even facing away from the sun.
	BACKLIGHT=whitening*(.49+.37*plume);
	EMISSION=whitening*(.075+.115*plume);
	ALPHA=volume*(1.-smoothstep(.58,1.,fringe))*(1.-smoothstep(.93,1.,UV.y));
}
