shader_type spatial;
render_mode cull_disabled;
uniform float wave_time;
varying float height;

void vertex() {
	height = VERTEX.y;
	float phase = wave_time*.9 + MODEL_MATRIX[3].x*.41 + MODEL_MATRIX[3].z*.32;
	float gain = min(max(VERTEX.y,0.)*.66,1.);
	VERTEX.x += sin(phase+VERTEX.y*1.3) * gain * gain * .21;
	VERTEX.z += cos(phase*.82+VERTEX.y) * gain * gain * .14;
}

void fragment() {
	float vein = .93 + .07*sin(UV.x*38. + sin(UV.y*24.));
	ALBEDO = mix(vec3(.018,.068,.051),vec3(.101,.24,.087),clamp(height*.59,0.,1.)) * vein;
	ROUGHNESS = .75;
	BACKLIGHT = vec3(.018,.075,.044);
}
