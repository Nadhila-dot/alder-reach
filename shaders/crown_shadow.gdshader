shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D coverage : filter_linear_mipmap, repeat_disable;
uniform float threshold;
void fragment(){
	ALPHA=UV.x<0. ? 1. : texture(coverage,UV).a;
	ALPHA_SCISSOR_THRESHOLD=threshold;
}
