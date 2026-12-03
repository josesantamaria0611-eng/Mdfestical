shader_type spatial;

uniform vec4 base_tint : source_color = vec4(.36,.19,.081,1.0);
varying vec3 deck_position;

void vertex() {
	deck_position = VERTEX;
}

void fragment() {
	vec3 p = deck_position;
	float bend = sin(p.z * 3.4 + p.x * 11.5) + .4 * sin(p.z * 9.0 + p.x * 38.0);
	float grain = sin((p.x + p.y * .75) * 89.0 + bend * 1.24);
	float fine_phase = (p.x + p.y) * 243.0 + bend * 5.5;
	float fine = sin(fine_phase) * (1.0 - smoothstep(.28, 1.55, fwidth(fine_phase)));
	float scratches = smoothstep(.64,.98,grain) * (.35 + .65 * sin(p.z * 26.0 + sin(p.x*29.0)));
	float bleaching = .94 + .13 * sin(p.x * 24.0 + p.z * 1.4) + .07 * fine;
	ALBEDO = base_tint.rgb * bleaching * (1.0 - max(scratches, 0.0) * .24);
	ROUGHNESS = .84 + grain * .07;
}
