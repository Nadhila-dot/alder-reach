shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 sun_uv;
uniform bool shafts;
uniform bool driving;

void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 c=textureLod(frame,uv,0.).rgb;
	vec2 delta=sun_uv-uv;
	float radius=length(delta*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.));
	// Integrate openings between branches back toward the projected sun.
	// This pass supplements the shadowed world fog with fine rays from the canopy.
	float scatter=0.;
	float angle_fade=1.-smoothstep(.47,.85,length(sun_uv-.5));
	// The falloff below is exactly zero beyond this radius.
	if(shafts && angle_fade>.001 && radius<.91){
		float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
		float weight=1.;
		int samples=driving ? 4 : 6;
		for(int i=0;i<samples;i++){
			float s=(float(i)+jitter)/float(samples);
			vec2 sample_uv=uv+delta*(1.-s*s)*.892;
			vec3 hit=textureLod(frame,sample_uv,0.).rgb;
			float aperture=smoothstep(.48,.814,dot(hit,vec3(.42,.51,.07)));
			scatter+=aperture*weight*step(0.,sample_uv.y)*step(sample_uv.y,1.);
			weight*=driving ? .73 : .81;
		}
		scatter*=angle_fade*(driving ? .15 : .11)*(1.-smoothstep(.09,.91,radius));
	}
	float lum=dot(c,vec3(.24,.66,.10));
	vec2 d=uv*2.-1.;
	float falloff=1.-.15*smoothstep(.25,1.94,dot(d,d));
	vec3 shade=vec3(.011,.015,.021)*(1.-smoothstep(.03,.42,lum));
	vec3 grade=mix(c,vec3(lum),.05)*vec3(1.015,1.,.993)+shade;
	grade*=.936;
	grade+=vec3(1.,.674,.31)*scatter*(.42+.37*exp(-radius*10.))*(1.-.48*lum);
	COLOR=vec4(grade*falloff,1.);
}
