// Tiled material samples in millimetres of undeformed skin. No facial features
// or lighting baked into the swatches. Keep mip footprints inside a quadrant.
uniform sampler2D dermis : filter_linear_mipmap_anisotropic, repeat_disable;

vec3 swatch(vec2 p, vec2 cell) {
	vec2 st = abs(fract(p*.5)*2.-1.);
	vec2 uv = cell*.5+.018+st*.464;
	vec2 dx = dFdx(p)*.464;
	vec2 dy = dFdy(p)*.464;
	vec3 local = textureGrad(dermis,uv,dx,dy).rgb;
	vec3 mean = textureLod(dermis,uv,5.).rgb;
	return clamp((local-mean)/max(mean,vec3(.16)),vec3(-.69),vec3(.62));
}

vec3 skin_grain(vec2 mm, float brown) {
	vec2 p = mm*vec2(1.,-1.);
	vec3 grain = swatch(p/vec2(66.,71.)+vec2(.37,.68),vec2(brown,0.));
	vec3 fine = swatch(p/vec2(31.,35.)+vec2(.74,.23),vec2(0.,1.));
	float face = 1.-smoothstep(52.,84.,abs(mm.x));
	float malar = 1.-smoothstep(7.,35.,abs(mm.y+24.));
	return mix(fine*.49,grain,face*(.29+.71*malar)) + fine*.28;
}

// The outer nostril rolls forward over a recessed floor. Match the
// displacement of the shared bind loops, keeping the septum unoccluded.
float alar_occlusion(vec2 p) {
	float x = abs(p.x)-7.6;
	float arc = p.y+42.-.24*x+.082*x*x;
	return 1.-smoothstep(.31,1.21,length(vec2(x*.218,arc*.49)));
}

float brow_falloff(vec2 p) {
	vec2 arch = vec2(abs(p.x),p.y);
	float edge = abs(arch.y-19.-3.6*sin((arch.x-14.)*.071));
	return (1.-smoothstep(1.,6.,edge))*smoothstep(6.,13.,arch.x)*(1.-smoothstep(42.,54.,arch.x));
}

// Height in metres on the deformed surface. The secondary complexion
// chart has a different orientation from the original tangent normal.
// A screen derivative carries the relief across that UV seam.
vec3 micro_relief(vec3 pos, vec3 n, vec3 grain, float mask) {
	vec3 a = cross(dFdy(pos),n);
	vec3 b = cross(n,dFdx(pos));
	float det = dot(dFdx(pos),a);
	float h = dot(grain,vec3(.000051,.000105,.000022));
	vec3 slope = (a*dFdx(h)+b*dFdy(h))*sign(det)/max(1.e-12,abs(det));
	return normalize(n-slope*mask*min(1.,.23/max(.001,length(slope))));
}

// Soft colour falloff across the terminator and a narrower oily highlight.
// Shadow attenuation is still the game's, so a lamp behind a wall adds no fill.
varying float translucency;

#ifndef FINCH_PORTRAIT
void light() {
	float facing = dot(NORMAL,LIGHT);
	vec3 wrap = vec3(.375,.32,.29);
	vec3 soft = max(vec3(0.), (facing + wrap)/(1.+wrap));
	vec3 incident = LIGHT_COLOR*ATTENUATION/PI;
		// Distribute some irradiance across the terminator of a thin fold.
	// Shadowing and attenuation still come from each individual light.
	vec3 spread = vec3(.37,.294,.266) + .51*soft;
	soft=mix(soft,spread,translucency);
	DIFFUSE_LIGHT += incident*soft;
	vec3 half_ray = normalize(VIEW+LIGHT);
	float nh = clamp(dot(NORMAL,half_ray),.0,1.);
	float gloss = 1.-ROUGHNESS;
	float spec = pow(nh,19.)*.021 + pow(nh,108.)*.116*gloss;
	SPECULAR_LIGHT += incident*spec*(.5+1.2*gloss)*smoothstep(-.17,.46,facing);
}
#endif

// Shape the side wall of the nose, the orbital rim and the folded skin
// around the mouth. Use millimetres in the neutral face UV, so details
// follow lids, cheek and philtrum as the expression changes.
vec3 skin_planes(vec2 p) {
	float a=abs(p.x);
	float trough = p.y+11.-.022*(a-32.)*(a-32.);
	float cheek = 1.-smoothstep(1.,21.,abs(a-32.));
	float nasal = 1.-smoothstep(8.,25.,abs(p.y+19.));
	float groove = abs(a-10.+.057*p.y);
	float fossa = 1.-smoothstep(0.,9.,groove);
	float rim = smoothstep(-21.,-15.,p.y)*(1.-smoothstep(-10.,-5.,p.y));
	float blood = (1.-smoothstep(.4,2.6,abs(trough)))*cheek;
	float wing = abs(a-15.+.42*(p.y+44.));
	float fold = (1.-smoothstep(.61,3.5,wing))*(1.-smoothstep(4.,16.,abs(p.y+48.)));
	float corner = 1.-smoothstep(.3,1.24,length(vec2((a-21.)*.21,(p.y+67.)*.28)));
	vec3 c=vec3(1.)-vec3(.074,.122,.097)*blood-vec3(.05,.11,.077)*cheek*rim;
	c*=1.-.18*fossa*nasal-.19*fold-.43*corner;
	c+=vec3(.073,.058,.045)*nasal*(1.-smoothstep(1.,6.,a));
	// A warmer alar rim and the cool return below the mouth.
	float rim_warm = 1.-smoothstep(1.,10.,length(vec2(a-11.,p.y+37.)));
	c*=1.-rim_warm*vec3(.028,.16,.135);
	float labial = (1.-smoothstep(0.,4.,abs(p.y+78.-.009*a*a)))*(1.-smoothstep(3.,17.,a));
	c*=1.-vec3(.13,.145,.12)*labial;
	return c;
}
