shader_type spatial;

#include "res://world/stone_noise.gdshaderinc"

varying vec3 mineral_position;
varying vec3 mineral_normal;

void vertex() {
	mineral_position = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	mineral_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 p = mineral_position;
	vec3 n = abs(normalize(mineral_normal));
	vec3 blend = n*n*n;
	blend /= max(.001,blend.x+blend.y+blend.z);
	vec3 wedges = vec3(mineral_fractal(p.yz*2.3),mineral_fractal(p.xz*2.3),mineral_fractal(p.xy*2.3));
	float patterns = dot(wedges,blend);
	float band = sin(p.y*11.8 + 3.0*mineral_fractal(p.xz*.62));
	float deep = 1. - smoothstep(-.35, .31, p.y);
	vec3 limestone = mix(vec3(.15,.124,.087),vec3(.39,.34,.24),patterns + .096*band);
	ALBEDO = mix(limestone,limestone*vec3(.46,.68,.68),deep*.62);
	ROUGHNESS = .84+.12*patterns;
}
