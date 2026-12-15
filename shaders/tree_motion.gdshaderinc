#include "res://shaders/distance.gdshaderinc"

// Sheltered crowns stay still. Slow, sparse movement is confined to the
// ends of exposed shoots. Large woody limbs no longer sway independently.
float breeze(vec3 p){
	return smoothstep(.61,.95,sin(dot(p.xz,vec2(.29,.43))+.16*p.y));
}
vec3 crown_wind(vec3 p, float height, float tip, float time) {
	float weight=breeze(p)*tip*(.18+.24*smoothstep(2.,11.,height));
	float gust=sin(dot(p.xz,vec2(.14,.19))+time*.94);
	return vec3(.85,.24,.51)*gust*weight;
}

// Project the prevailing breeze onto the axes of each rotated tree.
vec3 local_wind(mat4 model,vec3 p,float height,float tip,float time) {
	mat3 axes=mat3(normalize(model[0].xyz),normalize(model[1].xyz),normalize(model[2].xyz));
	return transpose(axes)*crown_wind(p,height,tip,time);
}

// Distance to the car sightline. Only clear foliage in front of the vehicle.
global uniform bool driving_profile;
float bough_transition(float d) {
	return driving_profile ? smoothstep(29.,39.,d) : smoothstep(33.,45.,d);
}
float broad_transition(float d) {
	return driving_profile ? smoothstep(31.,41.,d) : smoothstep(36.,48.,d);
}
global uniform vec4 driving_target;
global uniform vec4 leaf_motion;
global uniform float leaf_range;
float sight_clearance(vec3 wp,vec3 eye) {
	vec3 arm=driving_target.xyz-eye;
	float t=clamp(dot(wp-eye,arm)/max(.01,dot(arm,arm)),0.,1.);
	float dist=length(wp-eye-arm*t);
	float radius=mix(.86,1.42,t);
	return mix(1.,smoothstep(.44*radius,radius,dist),driving_target.w);
}

// Golden-hour light points along Atmosphere.SUN. Backlighting is strongest
// looking towards the sun, with a broad shoulder for side-lit leaves.
global uniform vec4 daylight;
float leaf_scatter(vec3 ray) {
	float cosine=max(dot(normalize(ray),daylight.xyz),0.);
	return daylight.w*(.17*cosine+.83*cosine*cosine*cosine*cosine);
}
// Water-level crowns are cooler, sun-exposed hillside trees more amber.
vec3 riparian_tint(vec3 root) {
	float dry=smoothstep(1.,18.,root.y);
	return mix(vec3(.85,1.025,1.2),vec3(1.125,.99,.87),dry);
}
