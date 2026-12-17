// Local sky occlusion beneath the chassis, including the four tire footprints.
// Follows the parked car on foot and the engine in the exterior train view.
global uniform vec4 driving_target;
global uniform vec3 axle_right;
global uniform vec3 axle_back;
float chassis_light(vec3 p){
	vec3 d=p-driving_target.xyz;
	if(dot(d,d)>16.)return 1.;
	vec2 footprint=abs(vec2(dot(d,axle_right),dot(d,axle_back)));
	float contact=length((footprint-vec2(.89,1.24))*vec2(3.4,2.8));
	float body=length(max(footprint-vec2(.39,1.32),vec2(0.)));
	float near_ground=1.-smoothstep(.32,.88,abs(dot(d,cross(axle_back,axle_right))+1.4));
	return 1.-near_ground*(.28*(1.-smoothstep(.03,1.05,body))+.53*(1.-smoothstep(.26,1.32,contact)));
}
