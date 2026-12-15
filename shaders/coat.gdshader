shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fine : source_color, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float hair=texture(fine,(p.xy+p.zy*vec2(.58,.21))*vec2(2.55,.68)).r;
	ALBEDO=COLOR.rgb*(.77+min(.56,hair*2.8));
	ROUGHNESS=.91;
	RIM=.059;
	RIM_TINT=.68;
}
