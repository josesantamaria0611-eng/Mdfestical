uniform float wave_time;
uniform float daylight = 1.0;
uniform vec4 waves[5];
uniform vec4 vessel = vec4(1000., 1000., 1., 0.);
uniform float wake_strength;
uniform vec3 sun_direction = vec3(.24,.63,.69);
varying vec3 surface_world;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 gradient = vec2(0.);
	for (int i = 0; i < 5; i++) {
		vec4 w = waves[i];
		float phase = dot(world.xz, w.xy) + wave_time * w.w;
		VERTEX.y += w.z * sin(phase);
		gradient += w.xy * w.z * cos(phase);
	}
	NORMAL = normalize(vec3(-gradient.x, 1.0, -gradient.y));
	surface_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

float ripple_corner(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

vec2 ripple_gradient(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 t = f*f*(3.-2.*f);
	vec2 d = 6.*f*(1.-f);
	float a = ripple_corner(cell);
	float b = ripple_corner(cell+vec2(1.,0.));
	float c = ripple_corner(cell+vec2(0.,1.));
	float e = ripple_corner(cell+vec2(1.));
	return d * vec2(mix(b-a,e-c,t.y),mix(c-a,e-b,t.x));
}

void fragment() {
	vec2 p = surface_world.xz;
	vec2 drift = vec2(wave_time*.26,wave_time*-.18);
	vec2 wind_basis = mat2(vec2(.79,.61), vec2(-.61,.79))*p;
	vec2 reach = wind_basis*vec2(.48,1.16)+drift;
	vec2 swell = ripple_gradient(reach+.45*ripple_gradient(p*.075+vec2(2.4,8.1)));
	vec2 wind_waves = ripple_gradient(wind_basis*vec2(1.91,2.91)-drift*2.63);
	vec2 ripple = (swell*.17 + wind_waves*.077) * vec2(.86,1.0);
	ripple *= 1. - smoothstep(16., 105., length(VERTEX));
	vec3 water_normal = normalize(NORMAL + TANGENT*ripple.x + BINORMAL*ripple.y);
	vec3 reflected = (INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), water_normal),0.)).xyz;
	float fresnel = .023 + .977*pow(1. - abs(dot(water_normal,normalize(VIEW))),5.);
	float radius = length(p*vec2(1.,.82));
	float shelf = max(1.-smoothstep(26.,48.,radius),.28*(1.-smoothstep(7.,21.,distance(p,vec2(42.,4.)))));
	float optical_depth = mix(12., .55, shelf);
#ifdef MDF_REFRACTION
	float scene_depth = texture(seabed_texture, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	scene_depth = scene_depth * 2. - 1.;
#endif
	vec4 seabed = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., scene_depth, 1.);
	optical_depth = clamp((-seabed.z / seabed.w) - (-VERTEX.z), 0., 32.);
	shelf = exp(-optical_depth*.46);
#endif
	vec3 body = mix(vec3(.012,.067,.156),vec3(.044,.54,.417),shelf)*mix(.42,1.,daylight);
	vec3 sky = mix(vec3(.35,.61,.72),vec3(.066,.27,.51),smoothstep(0.,.65,reflected.y));
	vec3 water = mix(body,sky*mix(.23,.75,daylight),.47*fresnel);
	float sun_glint = pow(max(0.,dot(normalize(reflected),normalize(sun_direction))),44.);
	water += vec3(.73,.39,.18)*sun_glint*daylight*.38;
	float breaker = 1.-smoothstep(.09,1.25,abs(radius-26.45+.37*sin(wave_time*.83+p.y*.24)));
	float lace = .63*sin(dot(p,vec2(1.38,1.77))+sin(p.y*3.1)+wave_time*.68)
		+.25*cos(dot(p,vec2(-2.44,1.05))-.8*wave_time);
	float foam = breaker*smoothstep(-.26,.50,lace);
	vec2 rel = p - vessel.xy;
	float along = -dot(rel, vessel.zw);
	float side = abs(dot(rel, vec2(-vessel.w,vessel.z)));
	float trace = 1.-smoothstep(.10,.72,abs(side-(.31+.21*along)));
	foam += wake_strength*trace*smoothstep(.12,.55,along)*(1.-smoothstep(3.,15.,along))*
		smoothstep(-.23,.54,lace+.23*sin(along*2.1-wave_time*2.2));
	foam += .23*smoothstep(.27,.54,surface_world.y)*smoothstep(.38,.73,lace)*(1.-shelf);
	foam = clamp(foam,0.,1.);
	float opacity = clamp(.31+.63*(1.-shelf)+.48*fresnel+foam*.38,.26,.98);
#ifdef MDF_REFRACTION
	vec2 offset = ripple * min(optical_depth,3.) * .014;
	vec3 transmission = textureLod(surface_texture, clamp(SCREEN_UV+offset,vec2(.002),vec2(.998)),.4).rgb;
	water = mix(transmission*exp(-optical_depth*vec3(.44,.17,.11)),water,opacity);
	opacity = .98;
#endif
	ALBEDO = mix(water,vec3(.75,.85,.83)*mix(.41,.83,daylight),foam);
	NORMAL = water_normal;
	ROUGHNESS = mix(.19,.67,foam);
	SPECULAR = .44;
	ALPHA = opacity;
}
