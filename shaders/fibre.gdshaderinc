uniform sampler2D fibres : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool swept = false;
varying vec3 along;
varying float visibility;
varying float glint;
varying float cuticle;

void fragment() {
	vec4 card = texture(fibres,UV,-.14);
	float t = UV2.x;
	// Blender writes .15 / .50 / .85 / .97 and glTF flips V.
	float layer = 1.-UV2.y;
	float dist = smoothstep(1.3,10.,-VERTEX.z);
	float light = mix(swept ? .54 : .22,1.,COLOR.a);
	float root = smoothstep(.0,.32,t);
	float tip = smoothstep(.64,.98,t);
	float depth = card.b-.5;
	// Fade the sides of the overlay ribbons before the alpha test.
	// Stagger root coverage along the baked fibres, keeping the core dense.
	float width = fract(UV.x*8.);
	float side = smoothstep(.28,.49,abs(width-.5));
	float closeup = float(swept)*(1.-dist);
	float body = smoothstep(.26,.44,layer);
	float fade_root = smoothstep(.0,.085+closeup*body*(.063-.096*depth),t);
#ifdef LOOSE_ENDS
	// Genuine variable coverage for the isolated strands at the silhouette.
	// They depth-test against the core without carving holes in each other.
	float local = fract(UV.x*8.);
	float filament = 1.-smoothstep(.05,.49,abs(local-.5));
	float ends = smoothstep(.0,.18,t)*(1.-smoothstep(.57,1.,t));
	float loose = smoothstep(.90,.96,layer);
	ALPHA = mix(min(.93,card.a*mix(1.9,3.,dist)),.79*filament*ends*line_coverage,loose);
	if (swept) {
		ALPHA *= mix(.53,1.,smoothstep(.0,.23,t))*(1.-.36*tip);
		ALPHA *= 1.-closeup*.42*side*(1.-loose);
	}
	ALPHA *= 1.-smoothstep(6.5,10.,-VERTEX.z);
#else
	ALPHA = card.a*fade_root*(1.-closeup*body*(.64*side+.27*tip));
	float edge = smoothstep(.28,.49,layer);
	ALPHA_SCISSOR_THRESHOLD = mix(.31,.136,dist)-edge*.054+closeup*body*(.036-.1*depth);
#endif
	along = normalize(TANGENT*(card.r*2.-1.) - BINORMAL*(card.g*2.-1.));
	// The normals were combed outwards in the bind pose. Both sides
	// of a ribbon sample the same environment at its curved surface.
	visibility = (.16+.84*light)*(.67+.33*root);
	// In the mid mips the comb has more structure than the averaged
	// depth texel. Carry subtle colour bands down the long outer waves.
	float flow = width*38.+1.21*sin(t*8.73+width*6.28);
	float ribbon = cos(flow)*(1.-smoothstep(.61,2.95,fwidth(flow)));
	// Separate nearby fibres within a broad reflection. Suppress the
	// subpixel band as the camera moves away, retaining the depth bake.
	float scatter = depth + .16*ribbon;
	glint = visibility*(.76+.95*scatter);
	if (swept) {
		glint*=(.38+.58*smoothstep(.0,.34,t))*(.78+.44*card.b);
		glint*=1.-.21*side*body;
	}
	cuticle = (swept ? .2 : .146)*scatter;
	ALBEDO = COLOR.rgb * (.66+.34*root+.11*tip)*(.94+.96*depth);
	ALBEDO *= 1.+(swept ? .34 : .104)*ribbon;
	ALBEDO *= mix(vec3(1.21,1.09,.95),vec3(.76,.90,.99),float(swept));
	// Approximate the broad sky reflection about the comb direction.
	// Ambient light scales the lobe down at night and inside the chapel.
	vec3 sky_half = normalize(mat3(VIEW_MATRIX)*vec3(0.,1.,0.)+VIEW);
	float axis = dot(along,sky_half)+cuticle;
	float sky = pow(max(0.,1.-axis*axis),18.);
	ALBEDO += vec3(.032,.026,.021)*sky*glint*(swept ? 1.06 : .43);
	AO = .36+.64*visibility;
	ROUGHNESS = mix(.62,.43,visibility);
	SPECULAR = (swept ? .207 : .146)*visibility;
}

void light() {
	float c = dot(along,LIGHT);
	float diffuse = sqrt(max(.0,1.-c*c));
	float incidence = clamp(.34+.66*dot(NORMAL,LIGHT),.03,1.);
	float rim = pow(max(.0,dot(-VIEW,LIGHT)),4.);
	vec3 energy = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += energy * visibility * (.09+.85*diffuse*incidence+1.55*rim*glint);
	float h = dot(along,normalize(LIGHT+VIEW));
	float shift = h+.068+cuticle;
	float primary = pow(max(.0,1.-shift*shift),swept ? 97. : 33.);
	float secondary = pow(max(.0,1.-(h-.19)*(h-.19)),19.);
	SPECULAR_LIGHT += energy * glint * (.38+.62*incidence)*(swept ? .55 : .39) *
			(vec3(.071,.066,.059)*primary + ALBEDO*.45*secondary);
}
