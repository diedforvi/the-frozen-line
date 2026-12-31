shader_type spatial;
render_mode cull_disabled;
uniform vec4 enamel:source_color;
uniform vec4 stripe:source_color;
varying vec3 tone;
varying vec2 world;
varying float pane;
void vertex(){
	float code=floor(COLOR.a*8.+.5);
	tone=pow(COLOR.rgb,vec3(2.2));
	if(code==1.)tone=enamel.rgb;
	if(code==2.)tone=enamel.rgb*.47;
	if(code==3.)tone=stripe.rgb;
	pane=step(7.5,code);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	float pole=abs(mod(-world.y-37.+22.,44.)-22.);
	float lamp=exp(-pole*.37);
	vec3 silver=vec3(.018,.064,.106);
	vec3 fire=vec3(1.,.345,.061);
	ALBEDO=mix(tone,vec3(.017,.041,.067),pane);
	EMISSION=pane*(silver*.54+fire*lamp*.561)+fire*lamp*tone*.289;
	METALLIC=.206;
	ROUGHNESS=mix(.47,.31,pane);
}
