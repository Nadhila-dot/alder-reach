shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D loom : repeat_enable, filter_linear_mipmap;
uniform sampler2D wear : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D canvas : source_color, repeat_enable, filter_linear_mipmap;

// Four material swatches. Mirror at tile boundaries and clamp the mip footprint
// inside each swatch to keep denim out of the leather at a grazing angle.
vec3 cloth(vec2 p,vec2 tile) {
	vec2 at = abs(fract(.5*p)*2.-1.);
	return textureGrad(wear,tile*.5+.014+.472*at,dFdx(p)*.472,dFdy(p)*.472).rgb;
}

void fragment() {
	vec3 p = vec3(UV.x, 1.-UV.y, 1.-UV2.y);
	vec3 dpdx = dFdx(p);
	vec3 dpdy = dFdy(p);
	vec3 w = abs(cross(dpdx,dpdy));
	w *= w;
	w /= max(1e-25,w.x+w.y+w.z);
	float id = round((UV2.x-.10)*6.25);
	float leather = float(id==1.);
	float denim = float(id==2.);
	float knit = float(id==3.);
	float rubber = float(id==4.);
	float metal = float(id==5.);
	vec2 tile = vec2(denim+knit,leather+knit);
	p *= 2.18+.58*leather-.27*knit;
	p += vec3(.51,.28,.43);
	vec3 texel = cloth(p.zy,tile)*w.x + cloth(p.xz,tile)*w.y + cloth(p.xy,tile)*w.z;
	vec2 coordinates = p.xy+.52*p.zz;
	vec3 grain = texture(loom,coordinates*1.9).rgb-.5;
	float salt = dot(texture(canvas,coordinates*.46).rgb,vec3(.25,.64,.11));
	float luma = dot(texel,vec3(.28,.57,.15));
	float relief = clamp(luma/(.087+.026*leather-.023*denim+.115*knit),.21,3.55);
	// Separate weave from broad folds in the swatch. The garment carries
	// its own large folds, so a repeated crease should never cross a knee.
	vec2 plane = w.z > w.x ? p.xy : p.zy;
	vec2 at = abs(fract(.5*plane)*2.-1.);
	vec3 local = textureLod(wear,tile*.5+.014+.472*at,4.2).rgb;
	float local_mean = dot(local,vec3(.28,.57,.15));
	float fibre = clamp((luma+.009)/(local_mean+.009),.43,1.94);
	// Warp follows the vertical panels and turns around the upper arm.
	// Fade the fine ribs a pixel before the Nyquist limit at follow distance.
	float warp = plane.x*147.+grain.x*.21+grain.z*.14;
	float rib = cos(warp*6.283185)*(1.-smoothstep(.12,.44,fwidth(warp)));
	float weave = 1.-max(max(leather,metal),rubber);
	float contrast = mix(.64,.48,knit);
	float variation = mix(1.,mix(relief,fibre,.51),contrast*(1.-.81*metal-.47*rubber));
	variation *= 1.+weave*rib*(.06+.052*knit);
	ALBEDO = COLOR.rgb * variation * clamp(.77+salt*1.47,.8,1.32);
	ALBEDO += vec3(.008,.006,.004)*max(0.,fibre-1.15)*(1.-metal);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	// Perturb in view space from the surface height. This works on
	// the rolled cuffs as well as stretched areas without a planar tangent.
	vec3 a = cross(dFdy(VERTEX),NORMAL);
	vec3 b = cross(NORMAL,dFdx(VERTEX));
	float det = dot(dFdx(VERTEX),a);
	float height = .00046*variation+.00009*grain.r+.000032*rib*weave;
	NORMAL = normalize(max(1e-14,abs(det))*NORMAL - sign(det)*(dFdx(height)*a+dFdy(height)*b));
	// Dirt catches on the sole and heel. A flexed vamp and scuffed toe
	// have a lighter wax layer than the boot shaft.
	float y = 1.-UV.y;
	float dirt = clamp(.5+1.8*grain.y+.34*(fibre-1.)+.5*salt,0.,1.);
	float mud = (1.-smoothstep(.03,.22,y-.042*dirt))*dirt;
	float polish = leather*(1.-smoothstep(.07,.16,y))*smoothstep(.06,.17,1.-UV2.y);
	ALBEDO = mix(ALBEDO,vec3(.086,.064,.045),mud*(.31-.145*rubber-.22*metal));
	// Abrasion follows the body in bind space. Thread and dye lose
	// saturation at the outside of the knee, the cuffs and the seams.
	float knee = 1.-smoothstep(.022,.118,abs(y-.514));
	float edge = 1.-smoothstep(.014,.048,abs(y-.97));
	float abrasion = weave*max(knee*denim,edge*(1.-knit))*smoothstep(.69,1.52,fibre+.31*grain.y);
	ALBEDO = mix(ALBEDO,ALBEDO*.78+vec3(.043,.036,.028),abrasion*.67);
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO += weave*(.022+.024*knit)*grazing*vec3(.92,.81,.69);
	ALBEDO += vec3(.024,.014,.008)*dirt*polish;
	ROUGHNESS = clamp(.76-.25*leather-.43*metal+.12*rubber+.12*grain.y-.13*(fibre-1.)+.13*mud,.23,.96);
	METALLIC = metal*.70;
	SPECULAR = .23+.10*leather+.21*metal-.085*rubber+.095*polish;
}
