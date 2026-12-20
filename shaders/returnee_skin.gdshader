shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/skin_detail.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_atlas : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_map : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D surface : filter_linear_mipmap, repeat_disable;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// Anatomical material regions in rest-space millimetres. Carry colour and
// broken capillaries through the expression. Sample clear skin on either
// side of the eyelids so no painted lashes or eye line survive a blink.
vec3 complexion(vec2 p, float orbit) {
	float a=abs(p.x);
	// Match the alae, cupid bow and corners to separate widths on the
	// pigment sheet. The living lid covers the centre of the closed eye.
	float mouth=smoothstep(50.,63.,-p.y);
	float wing=1.-smoothstep(4.,24.,abs(p.y+41.));
	float u=.502-p.x*(.00785+.00139*wing+.0011*mouth);
	float v=.377-p.y*.00612+.031*mouth;
	float aperture=1.-smoothstep(.76,1.18,length(vec2((a-33.)/21.,(p.y-1.)/12.)));
	vec2 top=vec2(u,mix(v,.306-.0023*p.y,aperture));
	vec2 lower=vec2(u,mix(v,.436-.0021*p.y,aperture));
	vec3 tone=mix(texture(pigment,top).rgb,texture(pigment,lower).rgb,
	              1.-smoothstep(-4.,3.,p.y));
	// Calibrate the arch independently so the moving brow never leaves
	// a second painted eyebrow above or below its own roots.
	float arch=smoothstep(9.,15.,p.y)*(1.-smoothstep(25.,39.,p.y))*smoothstep(5.,12.,a);
	vec2 browUV=vec2(.503-.00806*p.x,.239-.0081*(p.y-16.6-.018*p.x));
	tone=mix(tone,texture(pigment,browUV).rgb,arch);
	vec3 broad=textureLod(pigment,vec2(u,v),4.).rgb;
	vec3 detail=clamp(tone/max(vec3(.046),broad),vec3(.42),vec3(1.74));
	return tone*vec3(.97,1.027,1.048)*mix(detail,vec3(1.),max(arch,.37+.63*orbit));
}

void fragment() {
	vec3 source = texture(atlas,UV).rgb;
	vec3 bump = texture(normal_atlas,UV).rgb;
	vec3 paint = texture(skin,UV2).rgb;
	vec3 info = texture(surface,UV2).rgb;
	vec2 pt = (UV2-vec2(.5,.4375))*vec2(200.,-320.);
	float a = abs(pt.x);
	float donor = UV.x < -.25 ? 0. : COLOR.a;
	float mask = smoothstep(.17,.36,UV2.y)*(1.-smoothstep(.76,.89,UV2.y))*donor;
	float face = mask*(1.-smoothstep(52.,75.,a));
	float eye = 1.-smoothstep(.77,1.38,length((vec2(a,pt.y)-vec2(33.,6.))/vec2(19.,12.)));
	float bridge = 1.-smoothstep(6.,12.,length(vec2(a,pt.y)-vec2(14.,-36.)));
	float temple = smoothstep(30.,42.,pt.y);
	float brow = smoothstep(9.,16.,pt.y)*(1.-smoothstep(25.,32.,pt.y));
	// UV2 follows the folded lip loops through jaw rotation. The seam
	// turns up slightly either side of the central tubercle.
	float contact=pt.y+66.24-.33*smoothstep(4.,16.,a);
	float peak=1.-smoothstep(.25,5.7,abs(a-5.));
	float span=clamp(a/20.3,.0,1.);
	float upper=(6.47+1.15*peak)*(1.-span*span);
	float lower=8.64*(1.-span*span);
	float border=max(contact-upper,-contact-lower);
	float lip=(1.-smoothstep(-.93,1.14,border))*(1.-smoothstep(16.7,21.3,a));
	vec3 tone=complexion(pt,eye);
	vec3 colour=mix(source,paint,face*(.62+.38*max(max(eye,brow),max(temple,bridge))));
	float area=(1.-smoothstep(52.,66.,a))*(1.-smoothstep(77.,94.,-pt.y));
	float tip=1.-smoothstep(1.,6.,abs(pt.y+41.));
	float wing=tip*smoothstep(3.,7.,a)*(1.-smoothstep(11.,17.,a));
	colour=mix(colour,tone,face*area*(.54-.21*wing+.054*lip));
	// Close the pigment chart before it wraps round the mandibular angle.
	float jaw=smoothstep(40.,56.,a)*smoothstep(37.,63.,-pt.y);
	colour=mix(colour,vec3(.44,.194,.134),mask*jaw);
	// Broad colour across the philtrum. Preserve the tiny ridges with
	// surface relief, without projecting a baked highlight on the cupid bow.
	// Keep the side wall clear of the former crease in the source chart.
	float sidewall=face*(1.-smoothstep(2.,8.,length(vec2(a-11.,pt.y+31.))));
	colour=mix(colour,mix(paint,vec3(.474,.202,.146),.64),sidewall*.87);
	float philtrum=face*(1.-smoothstep(3.,9.,a))*(1.-smoothstep(2.,7.,abs(pt.y+53.)));
	colour=mix(colour,mix(paint,vec3(.51,.219,.147),.76),.73*philtrum);
	// Sample clean cheek colour just outside the vermilion so the
	// three source charts cannot leave extra seams or long red corners.
	float mouth_zone=face*(1.-smoothstep(18.,29.,a))*(1.-smoothstep(7.,14.,abs(contact)));
	vec3 surround=texture(pigment,vec2(.5-.26*clamp(pt.x/13.,-1.,1.),.814-contact*.006)).rgb;
	vec3 edge_skin=mix(vec3(.50,.226,.16),surround,.37);
	vec3 lip_colour=mix(vec3(.30,.105,.091),vec3(.462,.18,.153),smoothstep(.2,4.6,-contact));
	float roll=smoothstep(.8,3.6,-contact)*(1.-smoothstep(4.,7.,-contact));
	lip_colour+=vec3(.043,.031,.028)*roll;
	colour=mix(colour,mix(edge_skin,lip_colour,lip),.86*mouth_zone);
	// The lining and the baked cavity supply most of the contact shade.
	colour*=1.-.25*lip*face*(1.-smoothstep(.08,1.23,abs(contact)));
	// The donor has distinct atlas islands for the lash edge and oral
	// cavity. Keep both inside surfaces clear of complexion colour.
	float oral=step(.5,face)*float(UV.x<.063 || (UV.x>.199 && UV.x<.326 && UV.y>.60 && UV.y<.742));
	float lash=step(.5,face)*float(UV.x>.33 && UV.x<.43 && UV.y>.281 && UV.y<.443);
	colour=mix(colour,vec3(.017,.004,.006)+source*.023,oral);
	colour=mix(colour,mix(vec3(.445,.185,.145),vec3(.091,.034,.03),smoothstep(-4.,2.,pt.y)),lash);
	// This swatch is also used by the hands (the UV2 sentinel is outside the face).
	bool hand = UV2.x<.025 && UV2.y>.98;
	float nails = smoothstep(.55,.85,source.b/max(source.r,.001))*smoothstep(.185,.44,source.r);
	if (hand) {
		colour=mix(source,vec3(.49,.229,.155),nails);
	} else { nails=0.; }
	float ear = smoothstep(54.,65.,a)*(1.-smoothstep(14.,23.,abs(pt.y+42.)));
	colour=mix(colour,vec3(.49,.206,.145),ear);
	colour=mix(vec3(.488,.219,.141),colour,donor);
	// Fade out the donor torso chart under the jaw. The front and back
	// of the neck meet on the same colour at the edge of the collar.
	if (!hand) {
		float duct=1.-smoothstep(.4,1.35,length(vec2((a-18.)/4.5,(pt.y+2.)/3.)));
		colour=mix(colour,vec3(.39,.165,.131),duct*face*.89);
		float throat=smoothstep(88.,111.,-pt.y)*donor;
		colour=mix(colour,vec3(.411,.183,.136),throat);
	}
	vec3 grain=vec3(0.);
	if (hand) {
		// Continuous donor UVs along the back of the hand. Do not carry
		// face pigment into a nail or a fingertip.
		colour*=1.+swatch(UV*9.,vec2(0.,1.))*.38*(1.-nails);
		if (COLOR.g>.56) {
			colour*=vec3(.84,.91,.95);
			colour=mix(colour,vec3(.438,.238,.194),.19+.26*nails);
		}
	} else { grain=skin_grain(pt,0.); }
	// More pigment variation on the bridge and across the cheeks.
	// Restrict it to the exposed band below the eye sockets.
	float freckles=face*(1.-smoothstep(41.,60.,a))*
			(1.-smoothstep(6.,18.,abs(pt.y+22.+.12*a)));
	colour*=1.+vec3(.61,.91,1.02)*freckles*clamp(grain.r,-.27,.16);
	float flank=smoothstep(5.,26.,a)*(1.-smoothstep(40.,69.,a));
	float flush=flank*(1.-smoothstep(4.,27.,abs(pt.y+22.)));
	colour*=mix(vec3(1.),vec3(1.032,.936,.925),flush);
	// Warm crease in the moving upper lid, with a cooler return
	// below the orbit. Fade both towards the bridge.
	float orbit=smoothstep(12.,23.,a)*(1.-smoothstep(42.,53.,a));
	float crease=pt.y-10.1+.018*(a-35.)*(a-35.);
	// A warm edge at the lashes fades into the lid. Unlike a line at
	// screen height, this stays on the mobile rim as the eye closes.
	float tarsus=pt.y-6.1+.024*(a-34.)*(a-34.);
	float rim_shade=1.-smoothstep(.1,3.2,abs(tarsus));
	colour*=1.-face*orbit*rim_shade*vec3(.32,.41,.46);
	float fold_ao=1.-smoothstep(.18,2.3,abs(crease));
	colour*=1.-face*orbit*fold_ao*vec3(.22,.29,.31);
	// Vertical vermilion relief fans towards the corners. Average
	// it away over less than a pixel to keep the moving highlight calm.
	float lip_u=pt.x*(5.1-.038*contact)+3.42*grain.y;
	float ridges=cos(lip_u)*(1.-smoothstep(1.2,3.1,fwidth(lip_u)));
	grain+=vec3(.089,.133,.091)*lip*ridges;
	colour*=1.+grain*face*.55;
	colour*=mix(vec3(1.),skin_planes(pt),face*.47);
	// Keep some capillary colour in the trough, softening the edge of
	// the lower lid where the donor portrait also carries shadow.
	float arc=a-32.;
	float under=pt.y+10.3-.022*arc*arc-.13*arc;
	float trough=orbit*(1.-smoothstep(2.,9.,abs(under+2.)));
	colour=mix(colour,vec3(.315,.146,.128),face*trough*.4);
	// The little folds below the mobile lid follow the rest UV of
	// the cheek. Fade fine relief once a fold falls below a pixel.
	float drift=.36*sin(.54*a+.1*pt.x)+.11*sin(1.49*a);
	float line=under+drift;
	float width=max(.29,.55*fwidth(line));
	float fold=1.-smoothstep(.05,width+.45,abs(line));
	float fine=1.-smoothstep(.02,width+.22,abs(under+2.4+.51*drift+.125*arc));
	float strength=face*orbit*(1.-smoothstep(.6,1.65,width));
	colour*=1.-strength*(.17*fold+.089*fine);
	grain+=vec3(.16,.24,.13)*strength*(fold+.47*fine);
	// Colour in the folds stays with the underlying cheek as it lifts.
	float cheek=1.-smoothstep(.1,1.31,length(vec2((a-26.)/27.,(pt.y+21.)/17.)));
	colour*=1.+cheek*face*vec3(.01,-.023,-.036);
	// Soft pigment at the scalp rather than a flat line under the roots.
	float roots_y=51.+1.9*sin(pt.x*.145)-.006*pt.x*pt.x+grain.x*9.;
	colour*=mix(vec3(1.),vec3(.32,.235,.21),smoothstep(roots_y-12.,roots_y+17.,pt.y)*mask);
	// A translucent septum divides the two occluded airways. The warm
	// return from below stops the shadow joining into one black strip.
	float septum=tip*(1.-smoothstep(1.4,5.9,a));
	float rim=tip*(1.-smoothstep(1.,5.6,abs(a-14.)));
	colour=mix(colour,vec3(.48,.192,.137),face*(.68*septum+.37*rim));
	float airway=alar_occlusion(pt);
	float recess = 1.-smoothstep(.35,1.27,length(vec2((a-8.)/4.15,(pt.y+41.8-.24*(a-8.))/2.3)));
	// Tuck the edge of the ala into the cheek.
	float sulcus=length(vec2((a-15.+.038*(pt.y+39.)*(pt.y+39.))/2.1,(pt.y+39.)/6.));
	colour*=1.-.105*face*(1.-smoothstep(.05,1.2,sulcus));
	colour*=1.-.39*face*max(airway,recess);
	float naris=length(vec2((a-8.)/4.42,(pt.y+42.-.18*(a-8.)+.072*(a-8.)*(a-8.))/1.57));
	colour*=1.-.71*face*(1.-smoothstep(.58,1.19,naris));
	colour=mix(colour,vec3(.29,.118,.079),face*brow_falloff(pt)*.09);
	float arch=pt.y-16.7-5.12*sin((a-11.)*.073)-pt.x*.026;
	float bed=(1.-smoothstep(1.2,max(1.8,5.3-.052*(a-11.)),abs(arch+grain.g*3.)))*
			smoothstep(8.,16.,a)*(1.-smoothstep(42.,53.,a));
	// Lay a tapered, feathered brow underneath the moving guard hairs.
	float slope=mix(.12,1.36,smoothstep(12.,39.,a));
	float tuft=sin(4.9*(a-slope*pt.y)+grain.r*16.);
	float feather=bed*(.82+.18*tuft);
	colour=mix(colour,vec3(.048,.021,.015),face*feather*.41);
	// Preserve the warm reflection beside the nose and the softer
	// return at the temples. Mottle the ridge without a flat red blush.
	float malar=1.-smoothstep(.3,1.2,length(vec2((a-34.)/21.,(pt.y+19.)/13.)));
	colour*=1.+face*malar*vec3(.028,-.029,-.043);
	// Signed bands from the neutral UV2 bake. Freckles are pigment,
	// pores perturb the light response and lip flutes follow the jaw.
	vec3 bands=hand ? vec3(0.) : texture(detail_map,vec2(.5,.4375)+pt*vec2(1.,-1.)/180.).rgb-vec3(128./255.);
	float clear_skin=1.-smoothstep(38.,49.,a+.41*max(pt.y,0.)+.46*max(-pt.y-50.,0.));
	bands*=clear_skin*(1.-sidewall);
	float flesh=face*(1.-max(lash,oral));
	// Break up broad warmth on the bridge with localized melanin.
	float spots=smoothstep(.085,.32,-bands.g)*freckles;
	colour*=1.-spots*vec3(.41,.47,.52);
	colour*=1.+flesh*(bands.g*vec3(1.18,1.35,1.48)+bands.b*.99*lip);
	grain+=vec3(.67,.97,.63)*(bands.r+.78*bands.b*lip);
	NORMAL=micro_relief(VERTEX,NORMAL,grain,face*.87);
	float old = donor*(1.-.48*face)*(1.-.89*max(ear,max(nails,max(bridge,eye)*mask)))*(1.-temple*mask);
	bump.xy = (bump.xy-.5)*old*.45+.5+face*(texture(relief,UV2).xy-.5)*.19;
	NORMAL_MAP=bump;
	NORMAL_MAP_DEPTH=.52;
	float roots=max(feather*face,1.-smoothstep(.12,.48,COLOR.r));
	vec3 tissue=mix(COLOR.rgb,vec3(.96,.94,.93),face*(.14*trough+.097*wing+.41*septum+.26*rim));
	ALBEDO=colour*tissue*vec3(.55,.543,.547)*mix(vec3(1.),vec3(.757,.878,.967),face);
	// Occlude the folded wet edge. Let the rounded lower lip catch light.
	float seam=max(oral,mouth_zone*(1.-smoothstep(16.,21.,a))*(1.-smoothstep(.30,1.59,abs(contact))));
	AO=mix(1.,info.r,face*.35)*(1.-.64*seam);
	ROUGHNESS=mix(mix(.59,clamp(info.g+grain.g*.16-.059*malar-.145*lip+.087*philtrum+.112*bands.r,.34,.68),face),.88,roots);
	ROUGHNESS=mix(ROUGHNESS,.96,seam);
	SPECULAR=mix(.305,.039,max(roots,seam));
	// Feed the light pass only skin over thin tissue. The mouth recess
	// and the inside lash line should never pick up transmitted light.
	float cartilage=1.-smoothstep(.46,1.23,length(vec2(a/17.,(pt.y+40.)/9.)));
	translucency=face*(1.-max(lash,oral))*(.337+.19*cartilage*(1.-.94*airway)+.079*lip);
	SSS_STRENGTH=(.20+.24*translucency)*(1.-roots);
	if (!FRONT_FACING) NORMAL=-NORMAL;
}
