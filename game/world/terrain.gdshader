shader_type spatial;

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
	ALBEDO = surface;
	ROUGHNESS = .94;
}
