shader_type spatial;
render_mode cull_back, depth_draw_always, depth_prepass_alpha, specular_schlick_ggx;

// Предварительный проход нужен для тени от единственной глыбы на снегу.
const bool monolith = true;
#include "res://ice/optics.gdshaderinc"
