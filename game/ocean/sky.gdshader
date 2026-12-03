shader_type sky;

uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float wave_time = 0.0;

float corner(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float field(vec2 uv) {
	vec2 base = floor(uv);
	vec2 t = fract(uv);
	t = t * t * (3.0 - 2.0 * t);
	float south = mix(corner(base), corner(base + vec2(1.0, 0.0)), t.x);
	float north = mix(corner(base + vec2(0.0, 1.0)), corner(base + vec2(1.0)), t.x);
	return mix(south, north, t.y);
}


void sky() {
	float elevation = max(EYEDIR.y, 0.0);
	vec3 horizon = mix(vec3(.055, .074, .132), vec3(.61, .79, .87), daylight);
	vec3 zenith = mix(vec3(.013, .022, .059), vec3(.084, .37, .69), daylight);
	vec3 air = mix(horizon, zenith, smoothstep(0.0, .85, elevation));
	vec2 plane = EYEDIR.xz / (elevation + .28) * 2.25 + vec2(wave_time * .006, 2.3);
	float mass = field(plane) * .61 + .27 * field(plane * 2.17) + .12 * field(plane * 5.3);
	float cloud = smoothstep(.50, .72, mass) * smoothstep(.017, .20, elevation);
	vec3 cloud_color = mix(vec3(.12, .16, .25), vec3(1.00, .95, .85), daylight);
	air = mix(air, cloud_color * mix(.72, 1.0, mass), cloud * .93);
	if (LIGHT0_ENABLED) {
		float facing = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		air += vec3(1.0,.68,.38) * pow(facing, 27.0) * .32 * daylight;
		air += vec3(1.0,.82,.60) * smoothstep(.9985,.9994,facing) * 2.8 * daylight;
	}
	COLOR = air;
}
