shader_type spatial;

#include "res://world/stone_noise.gdshaderinc"

uniform vec4 base_tint : source_color = vec4(.41,.53,.48,1.0);
varying vec3 stone_position;
varying vec3 stone_normal;

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stone_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 p = stone_position;
	vec3 n = abs(normalize(stone_normal));
	vec2 uv = n.y > .70 ? p.xz : vec2(n.x > n.z ? p.z : p.x, p.y);
	vec2 course = uv / vec2(.83,.39);
	course.x += mod(floor(course.y),2.0)*.5;
	course += vec2(mineral_noise(uv*28.)-.5,mineral_noise(uv*17.)-.5)*.032;
	vec2 seams = .5 - abs(fract(course)-.5);
	float mortar = 1.0 - smoothstep(.013,.042,min(seams.x,seams.y));
	float mottling = mineral_fractal(uv*2.8);
	float pitting = mineral_noise(uv*38.);
	float damp = smoothstep(.36,.73,mineral_fractal(uv*.81)) * (1.0 - smoothstep(1.0,4.3,p.y));
	vec3 cut_stone = base_tint.rgb * (.61 + .38*mottling + .13*pitting);
	cut_stone = mix(cut_stone, cut_stone * vec3(.42,.73,.58), damp*.71);
	ALBEDO = mix(cut_stone, cut_stone*.26, mortar*.82);
	ROUGHNESS = .89 + .10*pitting;
}
