shader_type sky;

uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float wave_time = 0.0;

float field(vec2 uv) {
	vec2 base = floor(uv);
	vec2 mix_uv = fract(uv);
	mix_uv = mix_uv * mix_uv * (3.0 - 2.0 * mix_uv);
	vec4 hash = fract(sin(vec4(dot(base, vec2(127.1, 311.7))) +
		vec4(0.0, 127.1, 311.7, 438.8)) * 43758.5453);
	return mix(mix(hash.x, hash.y, mix_uv.x), mix(hash.z, hash.w, mix_uv.x), mix_uv.y);
}

void sky() {
	float elevation = max(EYEDIR.y, 0.0);
	vec3 horizon = mix(vec3(.055, .074, .132), vec3(.54, .71, .79), daylight);
	vec3 zenith = mix(vec3(.013, .022, .059), vec3(.062, .27, .52), daylight);
	vec3 air = mix(horizon, zenith, smoothstep(0.0, .85, elevation));
	vec2 plane = EYEDIR.xz / (elevation + .28) * 2.25 + vec2(wave_time * .006, 2.3);
	float mass = field(plane) * .61 + .27 * field(plane * 2.17) + .12 * field(plane * 5.3);
	float cloud = smoothstep(.55, .77, mass) * smoothstep(.017, .20, elevation);
	vec3 cloud_color = mix(vec3(.12, .16, .25), vec3(.94, .90, .79), daylight);
	air = mix(air, cloud_color * mix(.72, 1.0, mass), cloud * .93);
	if (LIGHT0_ENABLED) {
		float facing = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		air += vec3(1.0,.68,.38) * pow(facing, 23.0) * .27 * daylight;
	}
	COLOR = air;
}
