shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/fir.gdshaderinc"
#include "res://shaders/spray_filter.gdshaderinc"
uniform sampler2D branches : filter_linear_mipmap;
uniform sampler2D leaves : filter_linear_mipmap;
uniform sampler2D lighting : filter_linear_mipmap;
uniform bool broad;
uniform bool timber;
uniform bool orientation;

varying vec3 normal;

void vertex(){
	// X was scaled to fit the allotted strip. Undo that scale for lighting.
	normal=normalize(vec3(MODEL_MATRIX[0].x,0.,MODEL_MATRIX[0].z))*NORMAL.x+
		vec3(0.,NORMAL.y,0.)+normalize(vec3(MODEL_MATRIX[2].x,0.,MODEL_MATRIX[2].z))*NORMAL.z;
}
void fragment(){
	vec2 size_px=broad ? vec2(768.,512.) : vec2(1536.,768.);
	vec2 dx=spray_grad(dFdx(UV),size_px),dy=spray_grad(dFdy(UV),size_px);
	vec3 n=normalize(normal);
	vec3 tint=COLOR.rgb;
	if(timber){
		tint*=broad ? vec3(.099,.073,.048) : vec3(.07,.047,.029);
	}else if(broad){
		vec4 light=textureGrad(lighting,UV,dx,dy);
		if(light.a<.443)discard;
		vec3 leaf=textureGrad(leaves,UV,dx,dy).rgb;
		float access=light.r*COLOR.a;
		vec3 along=normalize(cross(n,vec3(.001,1.,.003)));
		n=normalize(n+(along*(leaf.x-.5)+cross(n,along)*(leaf.y-.5))*1.34);
		vec3 dye=mix(vec3(.81,1.,1.1),vec3(1.19,1.,.73),light.b);
		tint*=leaf.b*mix(leaf.b,.77,.24)*dye*(.48+.63*access);
	}else{
		vec4 tex=textureGrad(branches,UV,dx,dy);
		if(tex.a<.475)discard;
		tint*=fir_surface(tex.rgb,n);
	}
	// The RG8 normal texture retains the render target's transfer curve.
	ALBEDO=orientation ? vec3(n.xy*.5+.5,0.) : tint;
}
