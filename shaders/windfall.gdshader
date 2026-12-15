shader_type spatial;
render_mode cull_disabled;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D soil : filter_nearest, repeat_disable;
uniform sampler2D mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, filter_linear_mipmap;
uniform float width_m;
varying vec2 world;

void vertex() {
	float d=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,MODEL_MATRIX[3].xyz);
	VERTEX*=1.-smoothstep(10.,16.,d);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y+=textureLod(height_tex,world/width_m+.5,0.).r-MODEL_MATRIX[3].y;
}
void fragment(){
	if(texture(soil,world/432.+.5).r<.5)discard;
	if(UV.x>1.5){
		vec2 uv=vec2(.248+.442*(UV.x-2.5),.86-.766*UV.y);
		if(texture(mask,uv).r<.47)discard;
		ALBEDO=COLOR.rgb*(.53+texture(skin,uv).g*2.56);
	}else{
		ALBEDO=texture(bark,world*2.).rgb*.61;
	}
	ROUGHNESS=.86;
	SPECULAR=.17;
}
