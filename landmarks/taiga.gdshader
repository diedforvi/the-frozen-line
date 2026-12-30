shader_type spatial;
render_mode cull_disabled, specular_disabled, alpha_to_coverage;
uniform sampler2D evergreen : filter_linear_mipmap,repeat_disable;
varying vec3 front;
varying vec3 right_direction;
varying float tint;
void vertex() {
	vec3 base = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float gap=abs(base.z-CAMERA_POSITION_WORLD.z);
	front=normalize((CAMERA_POSITION_WORLD-base)*vec3(1.,0.,1.));
	right_direction=normalize(cross(vec3(0.,1.,0.),front));
	VERTEX+=right_direction*UV2.x;
	VERTEX.y-=smoothstep(185.,234.,gap)*68.;
	tint=UV2.y;
}

void fragment() {
	vec4 foliage = texture(evergreen,UV);
	ALPHA = foliage.a;
	ALPHA_SCISSOR_THRESHOLD = .46;
	ALPHA_ANTIALIASING_EDGE = .33;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(evergreen,0));
	vec3 forward=normalize(front);
	vec3 normal=forward*.73+normalize(right_direction)*(foliage.g*2.-1.);
	normal.y=.085+foliage.b*.97;
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	vec3 bough=vec3(.029,.065,.060);
	vec3 firn=vec3(.474,.578,.685);
	vec3 pine=mix(bough,firn,pow(foliage.r,2.3));
	ALBEDO=pine*tint;
	ROUGHNESS=.94;
	AO=.93;
}

