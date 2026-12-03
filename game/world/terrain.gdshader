shader_type spatial;

uniform float wave_time;
uniform float daylight = 1.0;
varying vec3 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = ground_position.xz;
	float mottling = sin(p.x * 2.1 + cos(p.y * 1.5)) * cos(p.y * 2.45 - p.x * .82);
	float grain = sin(p.x * 13.1 + p.y * .4) * sin(p.y * 15.7 - p.x * .38);
	float ripples = sin((p.x + p.y * .42) * 4.2 + sin(p.y * .8) + sin(p.x * .31));
	float sand = 1.0 - smoothstep(.7, 2.25, ground_position.y);
	vec3 surface = COLOR.rgb * (.88 + .11 * mottling + .044 * grain + .045 * sand * ripples);
	float coast = 1.0 - smoothstep(-.55, -.07, ground_position.y);
	float depth = max(0.0, -ground_position.y);
	float rays_a = abs(sin(dot(p, vec2(2.6, .95)) + sin(p.y * 1.74 - wave_time * .7)));
	float rays_b = abs(sin(dot(p, vec2(-.42, 2.85)) + sin(p.x * 1.5 + wave_time * .64)));
	float caustic = pow(1.0 - min(rays_a, rays_b), 9.0) * (.3 + .7 * (1.0 - max(rays_a, rays_b)));
	float shallow_light = coast * exp(-depth * .085) * daylight;
	ALBEDO = mix(surface, surface * vec3(.66, .92, .97), coast * .72);
	EMISSION = vec3(.025, .21, .22) * caustic * shallow_light;
	ROUGHNESS = .94;
}
