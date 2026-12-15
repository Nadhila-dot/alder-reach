// All representations sample one screen-space mask. A pixel leaving one
// level enters the next on the same frame, even without temporal AA.
float lod_sample(vec2 pixel) {
	return fract(52.982*fract(dot(floor(pixel),vec2(.06711,.00584))));
}
