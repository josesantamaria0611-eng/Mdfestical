shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;
uniform float wave_time;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
varying vec3 world_position;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = .18 * p.x + wave_time * 1.2;
	float b = .14 * p.z - wave_time * .9;
	VERTEX.y += .30 * sin(a) + .20 * cos(b);
	NORMAL = normalize(vec3(-.054 * cos(a), 1.0, -.028 * sin(b)));
	world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float radial = length(p * vec2(1.0, .82));
	float beach = 1.0 - smoothstep(27.0, 49.0, radial);
	float reef = 1.0 - smoothstep(6.0, 21.0, distance(p, vec2(42.0, 4.0)));
	float shallows = max(beach, reef * .47);
	float a = p.x * 1.7 + p.y * 1.08 + wave_time * 1.1;
	float b = p.y * 1.8 - p.x * .56 - wave_time * .95;
	float c = p.x * 4.8 + p.y * 4.1 - wave_time * 2.25;
	float detail_fade = 1.0 - smoothstep(19.0, 115.0, length(VERTEX));
	float chop = (.109 * sin(a + sin(b)) + .076 * sin(b) + .026 * sin(c)) * detail_fade;
	vec3 wave_normal = normalize(NORMAL + TANGENT * chop + BINORMAL * (.092 * cos(b) + .057 * sin(a)) * detail_fade);
	float fresnel = pow(1.0 - abs(dot(wave_normal, normalize(VIEW))), 4.6);
	float tide = 26.25 + .28 * sin(wave_time * .86 + p.y * .23);
	float breaker = 1.0 - smoothstep(.06, 1.48, abs(radial - tide));
	float lacing = .53 * sin(a * 2.17 + sin(b * 2.91)) + .26 * cos(c) + .21 * sin(b * 4.6);
	float foam = breaker * smoothstep(.12, .67, lacing) + .2 * smoothstep(.78,.99,lacing) * (1.0-beach*.56);
	vec3 deep = mix(vec3(.025,.064,.103), vec3(.029,.14,.23), daylight);
	vec3 turquoise = mix(vec3(.033,.19,.22), vec3(.075,.47,.46), daylight);
	vec3 reflection = mix(vec3(.08,.12,.2), vec3(.26,.45,.63), daylight);
	ALBEDO = mix(mix(mix(deep, turquoise, shallows), reflection, fresnel * .72),
		vec3(.82,.93,.88), foam * (.32 + .51 * daylight));
	NORMAL = wave_normal;
	ROUGHNESS = .30 + .23 * foam + chop * .32;
	SPECULAR = .65;
	ALPHA = clamp(.90 - .63 * shallows + .48 * fresnel + .31 * foam, .23, .99);
}
