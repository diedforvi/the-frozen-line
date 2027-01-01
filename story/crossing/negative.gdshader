shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float focus=1.;
uniform float aperture=1.;
uniform float finder=0.;
uniform float grain=.009;
float speckle(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.1273,.1319));
	v+=dot(v,v.yzx+17.17);
	return fract((v.x+v.y)*v.z);
}
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
// Мягкое сглаживание только на контрастных контурах. В Mobile
// буфер глубины без MSAA соответствует текущему моменту склейки.
vec3 resolve(vec2 uv,vec3 centre){
	vec2 pixel=1./vec2(textureSize(frame,0));
	vec3 up=textureLod(frame,uv+vec2(.0,-pixel.y),0.).rgb;
	vec3 down=textureLod(frame,uv+vec2(.0,pixel.y),0.).rgb;
	vec3 left=textureLod(frame,uv+vec2(-pixel.x,.0),0.).rgb;
	vec3 right=textureLod(frame,uv+vec2(pixel.x,.0),0.).rgb;
	vec3 luma=vec3(.2126,.7152,.0722);
	vec2 edge=vec2(dot(left-right,luma),dot(up-down,luma));
	float weight=smoothstep(.017,.136,length(edge));
	vec2 dir=vec2(-edge.y,edge.x)/(max(abs(edge.x),abs(edge.y))+.00001);
	vec3 pair=textureLod(frame,uv-.61*dir*pixel,0.).rgb+textureLod(frame,uv+.61*dir*pixel,0.).rgb;
	return mix(centre,pair*.34+(up+down+left+right)*.08,weight*.58);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=uv*2.-1.;
	float d=textureLod(depth,uv,0.).x;
	vec4 world=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,d,1.);
	float dist=-world.z/max(.00001,world.w);
	float size=clamp(abs(1.-focus/max(.00001,dist)),0.,1.4);
	float out_of_focus=smoothstep(.273,.951,size);
	float level=out_of_focus*aperture;
	vec3 col=textureLod(frame,uv,level).rgb;
	if (level<.55)col=resolve(uv,col);
	vec2 f=vec2(p.x*1.12,p.y);
	float vignette=smoothstep(.46,2.1,dot(f,f));
	col*=1.-vignette*.283;
	float n=speckle(floor(FRAGCOORD.xy))-.5;
	col+=n*grain*(.31+col);
	if(finder>.01){
		// В широком окне оправа и метки сохраняют размер кадра 16:9.
		// Та же проекция ограничивает снежинки в flake.gdshader.
		p.x*=max(1.,VIEWPORT_SIZE.x*(9./16.)/VIEWPORT_SIZE.y);
		float radius=length(p*vec2(1.43,.93));
		float edge=1.-smoothstep(.963,1.15,radius);
		float cut=1.-smoothstep(1.102,1.139,radius);
		float barrel=smoothstep(.682,1.061,radius);
		vec3 optical=col*edge*edge;
		optical+=barrel*vec3(.039,.046,.039)*cut;
		float ring=exp(-abs(radius-1.11)*119.);
		optical+=ring*vec3(.047,.054,.041);
		// Риски на краю матового стекла. Не перекрывают буквы и болты.
		vec2 side=abs(p);
		float index=(1.-smoothstep(.001,.008,abs(p.y)))*smoothstep(.533,.614,side.x);
		index+=smoothstep(.534,.623,side.y)*(1.-smoothstep(.002,.006,abs(p.x)));
		optical=mix(optical,vec3(.019,.016,.009),index*.827);
		col=mix(col,optical,finder);
	}
	ALBEDO=max(col,vec3(.0));
	ALPHA=1.;
}
