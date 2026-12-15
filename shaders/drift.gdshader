shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform vec4 daylight;
varying float phase;
varying float glow;
varying float fade;
void vertex(){
	vec3 pos=MODEL_MATRIX[3].xyz;
	phase=pos.x+pos.z;
	pos+=vec3(.42*sin(TIME*.48+phase),.13*sin(TIME*.76+phase),.24*cos(TIME*.32+phase));
	vec3 to_cloud=pos-CAMERA_POSITION_WORLD;
	float distance_to_eye=length(to_cloud);
	fade=smoothstep(.8,3.1,distance_to_eye)*(1.-smoothstep(22.,58.,distance_to_eye));
	glow=daylight.w*pow(clamp(dot(normalize(to_cloud),daylight.xyz),0.,1.),4.);
	vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(pos,1.));
	VERTEX*=size;
}
void fragment(){
	float edge=1.-smoothstep(.04,.5,length(UV-.5));
	ALBEDO=vec3(1.25,.94,.47)*(1.+glow);
	ALPHA=edge*fade*(.05+.38*glow)*(.68+.32*sin(phase+TIME*1.66));
}
