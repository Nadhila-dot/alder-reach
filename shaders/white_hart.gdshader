shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float hair=texture(grain,(p.xy+p.zy*vec2(.6,.23))*vec2(3.1,.79)).r;
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.5);
	float coat=smoothstep(.016,.275,COLOR.r);
	vec3 pigment=mix(vec3(.014,.028,.033),vec3(.47,.79,.74),coat);
	float current=sin(13.*p.y+5.*p.x+hair*4.-TIME*1.28);
	ALBEDO=pigment*(.57+hair*2.24);
	EMISSION=vec3(.31,.89,.81)*(rim*.98+(.27+.12*current)*coat);
	ROUGHNESS=.74;
}
