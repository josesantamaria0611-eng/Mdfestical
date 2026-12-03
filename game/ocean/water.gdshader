shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;
uniform float wave_time;
varying vec3 world_position;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = .18 * p.x + wave_time * 1.2;
	float b = .14 * p.z - wave_time * .9;
	VERTEX.y += .30 * sin(a) + .20 * cos(b);
	NORMAL = normalize(vec3(-.054 * cos(a), 1.0, .028 * sin(b)));
	world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	float ripple = sin(world_position.x * 1.9 + world_position.z * 2.4 + wave_time) *
		cos(world_position.z * 1.1 - wave_time * 1.8);
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	// Match the starting shelf's coast and add foam where the waves break.
	float shore = 1.0 - smoothstep(.0, 1.3, abs(length(world_position.xz * vec2(1.0, .82)) - 27.0));
	float foam = shore * smoothstep(.16, .73, ripple);
	ALBEDO = mix(mix(vec3(.024,.32,.39), vec3(.36,.68,.75), fresnel),
		vec3(.83,.95,.92), foam * .75);
	ROUGHNESS = .24 + ripple * .07;
	SPECULAR = .8;
	ALPHA = clamp(.52 + .31 * fresnel + .2 * foam, .48, .97);
}
