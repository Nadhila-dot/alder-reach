shader_type canvas_item;
render_mode unshaded;
uniform sampler2D brush : filter_linear_mipmap;
uniform vec3 charge;
uniform bool contrast;
uniform vec2 sockets[3];

void fragment(){
	float pigment = 0.;
	for(int i=0;i<3;i++){
		vec2 d = UV-sockets[i];
		float blot = texture(brush,vec2(.375,.14)+clamp(d,-.5,.5)*.243).a;
		float radius = charge[i]*.48;
		pigment = max(pigment, smoothstep(.0,.05,radius-length(d)+.048*(blot-1.)));
	}
	COLOR.rgb *= mix(vec3(.9,.82,.69), vec3(.54,.94,.88),pigment);
	COLOR.a *= mix(contrast ? .92 : .69,1.,pigment);
}
