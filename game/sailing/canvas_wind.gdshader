shader_type spatial;
render_mode cull_disabled;

uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 dye : source_color = vec4(1.);
uniform float sea_time;
uniform float gust = .3;

void vertex() {
	float edge = pow(clamp(sin(UV.x * 3.14159) * sin(UV.y * 3.14159), 0., 1.), .72);
	float pulse = sin(sea_time * 3.2 - UV.x * 5.0 + UV.y * 2.0);
	float tremor = sin(sea_time * 7.5 + UV.y * 12.0 - UV.x * 9.0);
	VERTEX.z += edge * (.019 * tremor + (.033 + .064 * gust) * pulse);
}

void fragment() {
	ALBEDO = texture(weave, UV).rgb * dye.rgb;
	ROUGHNESS = .86;
	BACKLIGHT = ALBEDO * .17;
}
