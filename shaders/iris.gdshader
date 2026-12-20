shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D loom : repeat_enable, filter_linear_mipmap;

uniform bool source_eye = false;

// Horizontal gaze, vertical gaze and closure belong to the wearer.
instance uniform vec3 eye_pose = vec3(0.);
void fragment() {
	vec2 p = (UV2-.5)*(source_eye ? 2.13 : 2.205);
	// Low relief corneal refraction. The limbal ring recedes from the
	// tear film in a three-quarter view, while the sclera stays put.
	vec2 tangent_view = vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
	p += .095*tangent_view*(1.-smoothstep(.62,1.22,length(p)));
	float r = length(p);
	float theta = atan(p.y,p.x)/6.283185;
	// Radial striations broken by collarette and dark limbal ring.
	vec3 rays = texture(loom,vec2(theta,.04*r)).rgb;
	float band = smoothstep(.37,.62,r)*(1.-smoothstep(.66,.89,r));
	vec3 iris = COLOR.rgb*vec3(.229,.214,.195) * (.32+rays.g*.98+band*.36);
	iris += vec3(.029,.018,.005)*band;
	iris *= 1.-.8*smoothstep(.76,.99,r+.12*(rays.r-.5));
	iris = mix(vec3(.0025,.002,.003),iris,smoothstep(.41,.47,r));
	if (source_eye) {
		// Vary the iris stroma at two angular scales. Keep a soft charcoal
		// limbus around a desaturated olive iris and a warmer collarette.
		float ray = texture(loom,vec2(theta+.006*r,.39+.04*r)).g;
		iris = mix(vec3(.112,.145,.114),vec3(.229,.161,.073),
			(.29+.64*ray)*(1.-smoothstep(.39,.84,r)));
		iris *= .48+.63*rays.g+.44*ray;
		iris = mix(iris,vec3(.048,.052,.049),smoothstep(.74,1.,r+.136*(ray-.5)));
		iris = mix(vec3(.002,.002,.004),iris,smoothstep(.292,.38,r));
	}
	float corners = source_eye ? .56*smoothstep(1.43,2.67,abs(p.x)) : smoothstep(1.34,2.52,abs(p.x));
	vec3 sclera = mix(vec3(.247,.213,.189),vec3(.084,.029,.025),corners);
	float boundary=source_eye ? smoothstep(.91,1.136,r+.053*(rays.r-.5)) : smoothstep(.96,1.08,r);
	ALBEDO = mix(iris,sclera,boundary);
	// The fixed wet corner meshes share this shader with the moving globes.
	if (source_eye && COLOR.a < .5) {
		float duct=smoothstep(1.42,2.17,abs(p.x))*smoothstep(.02,.43,p.y);
		ALBEDO=mix(sclera*1.37,vec3(.484,.151,.118),duct);
	}
	if (source_eye) {
		ALBEDO*=mix(vec3(.68,.69,.7),vec3(.72,.71,.72),smoothstep(.86,1.22,r));
		ALBEDO*=1.-.39*(1.-smoothstep(.42,.55,r));
	}
	float lid = .39+.61*smoothstep(-.62,.47,p.y);
	float margin = 0.;
	float shadow = 1.;
	if (source_eye) {
		// The globe rotates through a fixed opening in the head. Its apex
		// is 12.1 mm ahead of the pivot, one UV2 unit spans 13.05 mm.
		// The fixed folds do not rotate with the globe.
		vec2 socket=(UV2-.5)*13.05-COLOR.a*12.1*sin(eye_pose.xy);
		float arch=1.-smoothstep(0.,17.,abs(socket.x));
		float top=socket.y+1.81+3.13*arch-eye_pose.z*9.53*arch;
		float bottom=1.32+4.74*arch-socket.y-eye_pose.z*2.21*arch;
		float contact=smoothstep(.1,3.2,min(top,bottom));
		shadow=.61+.39*smoothstep(.25,4.8,top);
		shadow=mix(1.,shadow,smoothstep(.55,.91,arch));
		// Shadow from the upper tarsal plate and warm light from the lower rim.
		lid=(.21+.79*smoothstep(.28,6.84,top))*(.88+.12*contact);
		ALBEDO*=1.-.16*smoothstep(6.,15.,abs(socket.x));
		margin=(1.-smoothstep(.0,.82,abs(bottom)))*arch;
		ALBEDO*=mix(vec3(1.59,1.45,1.35),vec3(1.19,1.13,1.04),smoothstep(8.,15.,abs(socket.x)));
		ALBEDO+=vec3(.024,.028,.021)*band*smoothstep(-.3,.54,p.y);
	} else {
		lid*=.56+.44*smoothstep(-.65,.38,p.y-.13*p.x*p.x);
		lid*=1.-.47*smoothstep(.41,.97,p.y);
	}
	ALBEDO *= lid * (1.-.39*corners);
	// Actual reflection vector follows the curved surface during saccades.
	// The corneal apex has a shorter radius than the surrounding sclera.
	// Resolve the local iris axes from UV2, as the donor's texture islands
	// rotate independently of the eyes. The derivative lengths cancel.
	float bulge = 1.-smoothstep(.65,1.24,r);
	vec2 dx = dFdx(UV2);
	vec2 dy = dFdy(UV2);
	float side = sign(dx.x*dy.y-dy.x*dx.y);
	vec3 du = (dFdx(VERTEX)*dy.y-dFdy(VERTEX)*dx.y)*side;
	vec3 dv = (dFdy(VERTEX)*dx.x-dFdx(VERTEX)*dy.x)*side;
	vec3 radial = p.x*du+p.y*dv;
	NORMAL = normalize(NORMAL+.25*bulge*radial/max(length(du),1.e-10));
	AO = lid;
	ROUGHNESS = mix(.26,.115,bulge);
	// The sky occupies the upper cornea even when the key light is
	// occluded. Reflect ambient radiance rather than painting a white dot.
	vec3 sky_ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float reflection = smoothstep(.42,.82,sky_ray.y);
	// A small aperture in the sky dome. Follow the reflection, fading at
	// the lid and limbus. This is lit by incident light and stays dark at night.
	// A broken band at the horizon catches the moving tear film even
	// when the brow masks the very top of the cornea. Keep the band in
	// world space and integrate the reflection across a pixel.
	float cone = min(.16,length(fwidth(sky_ray))*.34);
	vec3 aperture = normalize(vec3(.44,.23,-.88));
	float gleam = 1.-smoothstep(.024,.114+cone,length(sky_ray-aperture));
	float wet = 1.-smoothstep(.008,.074+cone,length(sky_ray-normalize(vec3(-.25,.22,-.9))));
	float glade = 1.-smoothstep(.018,.122+cone,length(sky_ray-normalize(vec3(.947,.24,-.18))));
	ALBEDO += (source_eye ? .52 : 1.)*vec3(.064,.083,.098)*reflection*(.23+.77*bulge);
	ALBEDO += vec3(.91,.98,1.)*(source_eye ? .32 : 1.)*(gleam*1.8+wet*.86+glade*1.48)*bulge/(1.+cone*12.);
	// The bright band between sky and land crosses the cornea even
	// when a point highlight leaves the visible aperture. Integrate its
	// width over a pixel, and mask it off the lower lid and sclera.
	float edge=sky_ray.y-.32-.041*sin(18.*sky_ray.x+3.*sky_ray.z);
	float horizon=1.-smoothstep(.008,.062+cone,abs(edge));
	float breakup=.36+.64*smoothstep(-.04,.32,cos(15.*sky_ray.x-7.2*sky_ray.z));
	ALBEDO+=(source_eye ? .19 : 1.)*vec3(.17,.202,.226)*breakup*horizon*bulge/(1.+cone*6.);
	if (source_eye) {
		ALBEDO*=.68+.32*smoothstep(.12,.48,lid);
		ALBEDO+=vec3(.053,.045,.042)*margin;
		// The lower iris receives light below the shadow of the upper lid.
		float crescent=band*smoothstep(-.25,.61,p.y);
		// Integrate the fine stromal rays before they reach subpixel width.
		float phase=theta*133.+rays.g*4.+.87*sin(12.*r);
		float fibres=sin(phase)*(1.-smoothstep(.65,3.1,fwidth(phase)));
		ALBEDO+=crescent*vec3(.021,.022,.013);
		ALBEDO*=1.+(.33*fibres+1.27*(rays.r-.5))*band;
		ALBEDO*=1.-.10*smoothstep(1.,1.42,r);
		ALBEDO+=vec3(.043,.021,.02)*smoothstep(1.51,2.25,abs(p.x));
		ALBEDO*=1.-.22*(1.-smoothstep(.2,.55,r));
		// Soft tissue meets the white of the eye away from the cornea.
		float limbus=boundary;
		ALBEDO+=vec3(.033,.037,.039)*(.49+.51*lid)*limbus*(1.-corners*.58);
		ALBEDO+=vec3(.021,.009,.008)*limbus*corners;
		ALBEDO+=vec3(.013,.015,.014)*band;
		if (COLOR.a < .5) {
			float tear=length((p-vec2(sign(p.x)*2.03,.48))*vec2(.88,1.3));
			ALBEDO+=vec3(.33,.272,.246)*(1.-smoothstep(.035,.152,tear));
		}
		ALBEDO*=1.-vec3(.012,.071,.004)*(1.-limbus);
		ALBEDO*=shadow;
		ALBEDO+=vec3(.021,.019,.015)*band*smoothstep(-.38,.51,p.y);
		ALBEDO+=vec3(.17,.19,.21)*wet*bulge/(1.+cone*9.);
		ALBEDO+=vec3(.019,.021,.024)*(1.-smoothstep(.15,.42,r));
		// Broader, rougher film away from the apex. Only the moving
		// globe carries the corneal highlight, never the static folds.
		ROUGHNESS=mix(.34,.164,bulge*COLOR.a);
	}
	SPECULAR = source_eye ? .185 : .53;
}

void light() {
	vec3 half_vector = normalize(VIEW+LIGHT);
	float diffuse=max(0.,dot(NORMAL,LIGHT));
	float nh=max(0.,dot(NORMAL,half_vector));
	float highlight=pow(nh,294.);
	if (source_eye) {
		// Combine a compact sun reflection with the wider skirt of
		// the corneal film. Both follow the actual incident light.
		highlight=(.72*pow(nh,416.)+.26*pow(nh,64.))*(1.-smoothstep(.167,.345,ROUGHNESS));
	}
	vec3 flux=LIGHT_COLOR*ATTENUATION;
	DIFFUSE_LIGHT+=flux*(.1+.54*diffuse)/PI;
	SPECULAR_LIGHT+=flux*highlight*(source_eye ? .124 : .61);
}
