// Both the visible sprig and the eight-view baker decode the same
// needle slopes, interior shading, young tips and brown central rib.
vec3 fir_surface(vec3 sample_data, inout vec3 n) {
	vec2 slope=sample_data.rg*2.-1.;
	vec3 side=normalize(cross(n,vec3(.001,1.,.003)));
	n=normalize(n+.62*(side*slope.x+cross(n,side)*slope.y));
	float light=sample_data.b;
	vec3 dye=mix(vec3(.45,.73,.56),vec3(.91,.99,.49),smoothstep(.32,.87,light));
	vec3 green=dye*(.048+.50*light*light);
	return mix(vec3(.103,.062,.032),green,smoothstep(.103,.22,light));
}
