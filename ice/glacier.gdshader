shader_type spatial;
render_mode cull_back, depth_draw_always, depth_prepass_alpha, specular_schlick_ggx;

const bool monolith = false;
#include "res://ice/optics.gdshaderinc"
