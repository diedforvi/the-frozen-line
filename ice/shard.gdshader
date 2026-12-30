shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;
uniform sampler2D pressure : filter_linear_mipmap,repeat_enable;
uniform sampler2D rime : filter_linear_mipmap,repeat_enable;
varying vec2 plane;

// Редкие крупные отколы, тонкие пластины и мелкая крошка используют
// одну сетку. Форму каждого фрагмента задаёт неизменный набор параметров.
void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz-.5;
	float tip = smoothstep(-.4,.51,VERTEX.y);
	VERTEX.x *= 1.+.87*seed.x*(2.*tip-1.);
	VERTEX.y += .41*VERTEX.x*seed.y;
	VERTEX.z *= 1.+.72*seed.z*sign(VERTEX.x);
	plane = VERTEX.xy+vec2(.72,-.37)*VERTEX.z+seed.xy*2.813;
}

void fragment() {
	vec3 facet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	facet *= sign(dot(facet,NORMAL));
	vec4 ridge = texture(rime,plane*.417);
	vec4 veil = texture(pressure,plane*.294);
	facet = normalize(facet+vec3(ridge.rg-.502,veil.a-.5)*.216);
	float turn = clamp(dot(facet,VIEW),0.,1.);
	float fresnel = pow(1.-turn,2.4);
	float edge = smoothstep(.62,.98,UV.x+.22*(ridge.b-.414));
	float powder = smoothstep(.392,.667,.63*ridge.b+.37*ridge.a);
	float frost = clamp(.041+.19*UV.y+.42*edge+.25*fresnel+.29*powder+veil.r*.76,0.,1.);
	vec3 deep = COLOR.rgb*mix(vec3(.184,.254,.32),vec3(.578,.671,.772),UV.y);
	vec3 tint = mix(deep,vec3(.84,.927,.968),frost);
	ALBEDO = tint*(1.-veil.g*.53);
	NORMAL = facet;
	ROUGHNESS = .121+.274*edge+.136*powder;
	SPECULAR = .43;
	EMISSION = tint*(.008+.063*edge+.064*fresnel);
	ALPHA = COLOR.a*clamp(.523+.45*frost+.117*fresnel,0.,1.)*smoothstep(.079,.32,length(VERTEX));
}
