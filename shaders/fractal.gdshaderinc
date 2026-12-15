// Smooth value noise in world or flow coordinates.
float grain(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+1.),f.x),f.y);
}
float folds(vec2 p){
	mat2 twist=mat2(vec2(1.72,1.38),vec2(-1.38,1.72));
	return .51*field(p)+.28*field(twist*p)+.14*field(twist*twist*p)+.07*field(p*10.7);
}
