shader_type spatial;
#include "res://world/stone_noise.gdshaderinc"

uniform vec4 glyph_color : source_color = vec4(.15,.85,.72,1.);
uniform float wave_time;

void fragment() {
	vec2 p = (UV - vec2(.5))*vec2(2.23,2.45);
	float radial = length(p);
	float angle = atan(p.y,p.x);
	float band = 1.-smoothstep(.015,.036,abs(radial-.69));
	float knot = 1.-smoothstep(.012,.035,abs(radial-(.37+.17*cos(angle*8.))));
	float glow = (band*.56+knot*.79)*(.86+.14*sin(wave_time*1.7+angle*3.));
	float sediment = mineral_fractal(p*9.5);
	ALBEDO = mix(vec3(.135,.186,.146),vec3(.346,.383,.253),sediment);
	ALBEDO = mix(ALBEDO, glyph_color.rgb*.57,glow*.64);
	EMISSION = glyph_color.rgb*glow*.32;
	ROUGHNESS = .83;
}
