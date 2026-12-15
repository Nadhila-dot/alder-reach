// Avoid sampling a coarse silhouette across a foreshortened twig.
// Keep enough of the smaller gaps along its long axis at grazing angles.
vec2 spray_grad(vec2 delta,vec2 tile_size) {
	vec2 pixels=delta*tile_size;
	return delta*min(.71,12.*inversesqrt(max(.00001,dot(pixels,pixels))));
}
