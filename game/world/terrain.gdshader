shader_type spatial;

#include "res://world/stone_noise.gdshaderinc"

uniform float wave_time;
uniform float daylight = 1.0;
varying vec3 ground_position;
varying vec3 ground_normal;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = ground_position.xz;
	float y = ground_position.y;
	float slope = 1.0 - abs(normalize(ground_normal).y);
	float damp = (1.0 - smoothstep(-.3, .42, y)) * smoothstep(-.9,-.3,y);
	float coastal = 1.0 - smoothstep(.8, 1.82, y);
	float depth = max(0.,-y);
	float soil = mineral_fractal(p * .72);
	float grains = mineral_noise(p*23.0) * (1.0-smoothstep(18.,71.,length(VERTEX)));
	float wind_ribs = sin((p.x + p.y*.37)*8.6 + 2.2*mineral_fractal(p*.71));
	float cliff_mask = smoothstep(.17,.66,slope) * smoothstep(.22,1.1,y);
	vec2 stone_uv = vec2(.78*p.x + p.y*.27,y*1.71);
	float weathered = mineral_fractal(stone_uv * 3.6);
	float beds = sin(stone_uv.y*6.8 + mineral_fractal(p*.41)*3.);
	vec3 cliff = mix(vec3(.169,.145,.107),vec3(.37,.30,.195),weathered+.065*beds);
	vec3 turf = COLOR.rgb * (.68+.49*soil+.11*grains+wind_ribs*.045*coastal);
	vec3 surface = mix(turf,cliff,cliff_mask);
	surface *= 1.0 - damp*.23;
	float shaft = mineral_noise(p*.45+vec2(wave_time*.11,-wave_time*.19));
	float a = abs(sin(dot(p,vec2(2.55, .91))+2.3*shaft+wave_time*.77));
	float b = abs(sin(dot(p,vec2(-.51,2.77))-1.8*shaft-wave_time*.64));
	float caustics = pow(1.0-min(a,b),13.) * (.36+.64*(1.0-max(a,b)));
	float light = smoothstep(.04,.6,depth)*exp(-depth*.10)*daylight;
	ALBEDO = mix(surface,surface*vec3(.56,.74,.75),smoothstep(.1,3.2,depth));
	EMISSION = vec3(.055,.22,.225) * caustics * light * 1.9;
	ROUGHNESS = clamp(.88 - damp*.34 + (.5-grains)*.12, .48, .97);
}
