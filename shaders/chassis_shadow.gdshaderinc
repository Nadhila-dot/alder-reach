// Local sky occlusion beneath the chassis, including the four tire footprints.
// Use the actual car transform even when the driver has walked away.
global uniform vec4 driving_target;
global uniform vec2 axle_right;
float chassis_light(vec3 p){
	vec3 d=p-driving_target.xyz;
	if(dot(d,d)>16.)return 1.;
	vec2 footprint=abs(vec2(dot(d.xz,axle_right),dot(d.xz,vec2(-axle_right.y,axle_right.x))));
	float contact=length((footprint-vec2(.89,1.24))*vec2(3.4,2.8));
	float body=length(max(footprint-vec2(.39,1.32),vec2(0.)));
	float near_ground=1.-smoothstep(.32,.88,abs(d.y+1.4));
	return 1.-near_ground*(.28*(1.-smoothstep(.03,1.05,body))+.53*(1.-smoothstep(.26,1.32,contact)));
}
