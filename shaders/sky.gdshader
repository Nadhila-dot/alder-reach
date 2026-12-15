shader_type sky;

uniform float eerie=0.;
uniform float cover=0.;
uniform vec3 sun=vec3(.5,.38,-.77);
uniform sampler2D vault : filter_linear_mipmap, repeat_enable;

void sky(){
	vec3 d=EYEDIR;
	float h=max(0.,d.y);
	float mu=clamp(dot(d,sun),0.,1.);
	float dusk=1.-smoothstep(.12,.34,sun.y);
	float rise=smoothstep(.0,.23,h);
	// A single full resolution sample. Rotate the cloud deck around the
	// zenith with the sun. Explicit LOD avoids a stripe at the meridian.
	float turn=atan(d.x,-d.z)-atan(sun.x,-sun.z);
	vec2 uv=vec2(.59961+turn/TAU,clamp(acos(h)*2./PI,.001,.999));
	vec2 layer=textureLod(vault,uv,AT_CUBEMAP_PASS ? 3. : 0.).rg;
	float opacity=smoothstep(.29,1.,layer.r)*rise*.9;
	float rim=pow(mu,21.);
	float haze=pow(1.-h,4.);
	vec3 air=mix(vec3(.05,.194,.364),vec3(.49,.66,.86),haze);
	air+=vec3(.09,.073,.06)*rim+vec3(.12,.105,.095)*mu;
	vec3 silver=mix(vec3(.28,.35,.45),vec3(1.12,1.08,1.),smoothstep(.46,1.07,layer.g));
	silver+=vec3(.102,.085,.068)*rim*layer.g;
	vec3 high=mix(air,silver,opacity);
	high+=vec3(1.,.817,.61)*(.26*pow(mu,340.)+2.9*smoothstep(.99994,.999993,mu))*(1.-opacity*.91);
	high*=mix(vec3(1.),vec3(1.17,.79,.59),dusk);
	high+=dusk*vec3(.54,.18,.065)*haze;
	vec3 overcast=vec3(.65,.75,.9)*(.62+.51*layer.g+.35*opacity+.07*h);
	vec3 sky_color=mix(vec3(.092,.087,.07),mix(high,overcast,cover),smoothstep(-.17,.01,d.y));
	if(eerie>0.){
		vec3 night=mix(vec3(.009,.020,.045),vec3(.08,.13,.18),haze);
		float moon=1.6*smoothstep(.99978,.99988,mu)+.15*pow(mu,128.);
		night+=vec3(.69,.84,1.)*moon*(1.-opacity*.96)*(1.-cover);
		sky_color=mix(sky_color,mix(night,vec3(.064,.093,.132)*(.54+layer.g),.67*opacity+.26*cover),smoothstep(0.,.96,eerie));
	}
	COLOR=sky_color;
}
