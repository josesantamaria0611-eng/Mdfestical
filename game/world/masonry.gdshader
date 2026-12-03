shader_type spatial;

uniform vec4 base_tint : source_color = vec4(.41,.53,.48,1.0);
varying vec3 stone_position;

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = stone_position;
	float banding = sin(p.y * 18.7 + sin(p.x * 2.3) + sin(p.z * 2.1));
	float cavities = sin(p.x * 14.0 - p.y * 7.7) * cos(p.z * 13.1 + p.y * 10.0);
	float mottling = sin(p.x * 2.3 + p.z * 2.85) * cos(p.y * 2.7 - p.z * 1.95);
	float damp = smoothstep(.19,.91,mottling) * (1.0 - smoothstep(1.0,3.0, p.y));
	ALBEDO = base_tint.rgb * (.91 + .075 * banding + .085 * cavities);
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(.61,.81,.64), damp * .54);
	ROUGHNESS = .94;
}
