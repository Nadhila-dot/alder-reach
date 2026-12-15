shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform float field_width;
uniform sampler2D soil : filter_nearest, repeat_disable;
uniform sampler2D shelter : filter_linear_mipmap, repeat_disable;
global uniform bool driving_profile;
void vertex(){
	// All six vertices and the seed head belong to one blade. Projecting
	// the tip independently used to fold it into the neighbouring slope.
	vec2 root=(MODEL_MATRIX*vec4(UV2.x,0.,UV2.y,1.)).xz;
	float d=distance(CAMERA_POSITION_WORLD.xz,root);
	float height=1.-(driving_profile ? smoothstep(4.5,10.,d) : smoothstep(9.,19.,d));
	if (height<=0. || textureLod(soil,root/432.+.5,0.).r<.5) {
		VERTEX=vec3(0.);
	} else {
		// Moist hollows carry arching broad sedges, open slopes fine fescue.
		float damp=1.-smoothstep(.9,6.,MODEL_MATRIX[3].y+1.4*sin(root.x*.75+root.y*.54));
		float sedge=smoothstep(.5,.81,damp+.19*cos(root.y*3.5));
		float fescue=(1.-sedge)*smoothstep(-.55,.21,sin(root.x*.8+root.y));
		float along=1.-UV.y;
		vec2 width=vec2(NORMAL.z,-NORMAL.x)*((UV.x-.5)*.027)*(1.-along);
		VERTEX.xz+=width*(sedge-.42*fescue);
		VERTEX.xz+=(VERTEX.xz-UV2)*(.51*sedge-.28*fescue)*along;
		VERTEX.y*=1.+sedge*(.47-.49*along*along)-.18*fescue;
		COLOR.rgb*=mix(vec3(1.),vec3(.58,1.09,1.28),sedge)*mix(vec3(1.),vec3(1.21,1.,.84),fescue);
		float shade=textureLod(shelter,root/432.+.5,0.).r;
		COLOR.rgb*=mix(vec3(1.04,.98,.93),vec3(.49,.69,.82),shade);
		float base=textureLod(relief,root/field_width+.5,0.).r;
		float flex=pow(1.-UV.y,2.);
		float gust=sin(dot(root,vec2(.094,.135))+TIME*1.31)+.37*sin(root.x*2.37+root.y*1.59+TIME*2.61);
		VERTEX.y=(VERTEX.y+.11)*height-.11+(base-MODEL_MATRIX[3].y-.035)/max(.001,length(MODEL_MATRIX[1].xyz));
		VERTEX.xz=mix(UV2,VERTEX.xz,height);
		VERTEX.xz+=height*flex*(vec2(.043,.031)*gust+vec2(.018,.025)*sin(root.x*3.+TIME*3.));
	}
}
void fragment(){
	ALBEDO=COLOR.rgb*vec3(1.18,.93,.72)*(1.-.21*abs(UV.x-.5));
	ROUGHNESS=.97;
	BACKLIGHT=ALBEDO*vec3(1.04,.77,.27);
}
