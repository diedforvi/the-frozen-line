shader_type spatial;
render_mode cull_disabled, specular_disabled, alpha_to_coverage;

uniform sampler2D bough : source_color, filter_linear_mipmap,repeat_disable;
varying vec3 upper_normal;
varying vec2 canopy;
varying float bark_tint;

void vertex() {
	// Повторяемая окраска сохраняется при смещении секции в меню.
	float k=fract(abs(MODEL_MATRIX[0].x*41.562+MODEL_MATRIX[2].z*191.744+MODEL_MATRIX[0].z*103.71));
	bark_tint=.838+.26*k;
	upper_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	canopy=COLOR.rg;
}
void fragment() {
	vec4 tex=texture(bough,UV);
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.42;
	ALPHA_ANTIALIASING_EDGE=.27;
	ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(bough,0));
	// Заснеженный верх принимает свет неба. Сами иголки и сухие сучки
	// остаются объёмными, даже когда видна нижняя сторона лапы.
	float snow=smoothstep(.103,.63,tex.b)*canopy.y;
	vec3 normal=normalize(upper_normal+vec3(0.,snow*.781,0.));
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	float sky=mix(.232,1.012,canopy.x);
	vec3 dye=mix(vec3(.808,1.014,.942),vec3(1.),snow);
	ALBEDO=tex.rgb*sky*mix(vec3(1.),dye,canopy.y)*bark_tint;
	ROUGHNESS=.961;
}
