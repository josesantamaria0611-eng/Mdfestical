float mineral_corner(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mineral_noise(vec2 p) {
	vec2 root = floor(p);
	vec2 weight = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(mineral_corner(root), mineral_corner(root+vec2(1.,0.)), weight.x),
		mix(mineral_corner(root+vec2(0.,1.)), mineral_corner(root+vec2(1.)), weight.x), weight.y);
}

float mineral_fractal(vec2 p) {
	return mineral_noise(p)*.56 + mineral_noise(p*2.31+vec2(12.,3.))*.29
		+ mineral_noise(p*5.21+vec2(4.,22.))*.15;
}
