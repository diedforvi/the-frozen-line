shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform bool projector=false;
uniform float density=1.;
varying vec3 site;
varying float axial;
varying float side;
varying float view_factor;
void vertex() {
	vec3 axis=normalize(-MODEL_MATRIX[2].xyz);
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec3 to_eye=normalize(CAMERA_POSITION_WORLD-origin);
	vec3 crossbeam=normalize(cross(to_eye,axis));
	float dist=UV.y*(projector?14.:6.7);
	float r=projector?.188+.272*dist:.123+.402*dist;
	site=origin+dist*axis+(UV.x*2.-1.)*r*crossbeam;
	VERTEX=transpose(mat3(MODEL_MATRIX))*(site-origin);
	axial=dist;
	side=(UV.x*2.-1.)*r;
	view_factor=.74+.46*smoothstep(.35,1.,dot(to_eye,axis));
}
void fragment() {
	float r=projector?.188+.272*axial:.123+.402*axial;
	float width=side/r;
	float scatter=exp(-4.52*width*width)*(1.-smoothstep(.76,1.,abs(width)));
	float dist=projector?axial/14.:axial/6.7;
	float envelope=exp(-dist*4.11)*(1.-smoothstep(.56,1.,dist))*smoothstep(-.04,.16,site.y);
	ALBEDO=projector?vec3(1.,.616,.24):vec3(1.,.532,.176);
	ALPHA=density*view_factor*scatter*envelope*(projector?.423:.271);
}
