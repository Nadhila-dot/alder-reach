shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#define LOOSE_ENDS
varying float line_coverage;

void vertex() {
	line_coverage = 1.;
	// For the single strands only, widen the raster footprint by just
	// over a pixel. A subpixel ribbon otherwise disappears between pixel
	// centres, producing dots at the hairline as the head turns.
	if (UV2.y < .05) {
		// Some render targets invert Y. A signed scale would give the
		// coverage a negative denominator and turn dark roots white.
		float w = (PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.))).w;
		float pixel = 2.*max(0.,w)/(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
		float pad = min(.00082,.71*pixel);
		float side = sign(fract(UV.x*8.)-.5);
		VERTEX += TANGENT*side*pad;
		float width = mix(.00078,.00032,UV2.x);
		line_coverage = width/(width+2.*pad);
	}
}

#include "res://shaders/fibre.gdshaderinc"
