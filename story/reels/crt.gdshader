shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D broadcast : source_color, filter_linear, repeat_disable;
uniform float frame_index = 0.;
uniform float splice = 0.;
float grain(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment() {
	vec2 q=(UV-.5)*2.;
	float radius=dot(q,q);
	vec2 uv=(q*(.983+.043*radius))*.5+.5;
	float shade=1.-.27*radius;
	float tick=grain(vec2(frame_index,.53))-.5;
	float line=grain(vec2(floor(uv.y*337.),frame_index));
	float tracking=.0017*(line-.5)+.0012*tick;
	float seam=1.-smoothstep(.0,.11,abs(uv.y-.843-.023*tick));
	uv.x+=tracking+(.003*seam+.024*splice)*(line-.5);
	vec2 move=vec2(.00133+splice*.0041,0.);
	vec3 frame=texture(broadcast,uv).rgb;
	frame.r=texture(broadcast,uv+move).r;
	frame.b=texture(broadcast,uv-move).b;
	float luma=dot(frame,vec3(.299,.587,.114));
	frame=mix(vec3(luma),frame,.685);
	frame=pow(frame,vec3(1.16))*vec3(1.032,1.08,1.175);
	float grain_value=grain(floor(uv*vec2(789.,532.))+frame_index);
	float lines=1.-.14*cos(uv.y*1543.76)*(1.-smoothstep(.0012,.0038,fwidth(uv.y)));
	frame=frame*lines*shade+.025*grain_value+.015*line;
	frame+=vec3(.008,.015,.022)+splice*(.148*grain_value+.17*line);
	float edge=1.-smoothstep(.0,.03,max(abs(q.x),abs(q.y))-.936);
	float corner=length(max(abs(q)-vec2(.839,.796),.0)*vec2(.86,.738));
	float mask=(1.-smoothstep(.117,.139,corner));
	vec2 st=uv+vec2(.046*sin(uv.y*2.7),.12*sin(uv.x*3.1));
	float reflected=1.-smoothstep(.0,.084,abs(st.x-.137));
	frame+=vec3(.68,.87,1.)*reflected*.079*(1.-smoothstep(.13,.75,st.y));
	ALBEDO=mix(vec3(.006,.009,.012),frame*1.173,mask*edge);
}
