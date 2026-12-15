shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap;
varying vec3 p;
varying float rise;
global uniform bool driving_profile;
void vertex(){
	rise=VERTEX.y;
	float d=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	VERTEX*=1.-(driving_profile?smoothstep(9.,16.,d):smoothstep(16.,25.,d));
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 color=texture(stone,(p.xz+p.yy*.41)*2.6).rgb;
	if(!driving_profile && length(VERTEX)<10.){
		vec3 chip=texture(stone,(p.xz-p.yy*.58)*5.7).rgb;
		vec3 flecks=vec3(dot(chip,vec3(.31,.54,.15)));
		color=mix(color,clamp(flecks*1.63-.081,vec3(.03),vec3(.59)),1.-smoothstep(4.,10.,length(VERTEX)));
	}
	float dirt=smoothstep(-.07,.37,rise);
	ALBEDO=COLOR.rgb*(.44+color*2.2)*mix(.47,1.,dirt);
	SPECULAR=.21;
	ROUGHNESS=.8;
}
