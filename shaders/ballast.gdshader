shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D chips : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D loam : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D verge : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 ground;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	// Track coordinates control iron staining, oil down the centre and
	// occlusion at each tie. The stone pattern stays in world metres.
	float x=abs(UV.x);
	vec2 uv=ground*.913;
	vec3 rock=texture(chips,uv).rgb;
	vec3 mud=texture(loam,ground*.38).rgb;
	float centre=1.-smoothstep(.05,.54,x);
	float rust=1.-smoothstep(.056,.29,abs(x-.523));
	float shoulder=smoothstep(1.08,1.88,x+mud.r*.62);
	float tie=abs(fract(UV.y+.5)-.5);
	float crease=(1.-smoothstep(.16,.29,tie))*(1.-smoothstep(1.26,1.45,x));
	vec3 bed=mix(rock,vec3(dot(rock,vec3(.26,.59,.15))),.78)*vec3(.87,.84,.79);
	bed*=mix(.64,1.23,smoothstep(.027,.245,mud.r));
	bed=mix(bed,mud,.18+.59*shoulder);
	bed*=1.-.29*centre-.39*crease;
	if(x>1.17){
		vec3 grass=texture(verge,ground/4.3).rgb;
		float margin=x+.34*(grass.g-rock.r)+.53*(mud.r-.115);
		// Scatter the boundary through the gravel, preserving the underlying
		// grass and leaf litter between fingers of loose ballast.
		if(margin>1.76 && rock.g<.86*(margin-1.76))discard;
		bed=mix(bed,grass*vec3(.68,.82,.43),smoothstep(1.29,1.96,margin)*.78);
	}
	ALBEDO=bed*mix(vec3(1.),vec3(.74,.51,.39),rust);
	AO=1.-.61*crease-.28*rust;
	ROUGHNESS=.92-.18*centre;
	vec2 bump=texture(relief,uv).rg*2.-1.;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(bump.x,0.,-bump.y)*.86);
}
