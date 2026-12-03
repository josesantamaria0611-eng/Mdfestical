shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_disabled;

#define MDF_REFRACTION
uniform sampler2D surface_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D seabed_texture : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://ocean/water_surface.gdshaderinc"
