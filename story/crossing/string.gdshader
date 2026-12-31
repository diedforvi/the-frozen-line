shader_type spatial;
uniform float t=.0;
uniform float air=.0;
uniform float roll=.0;
void vertex() {
	float f=UV.x;
	float free=sin(3.141593*f);
	float loose=smoothstep(.285,.48,f)*(1.-smoothstep(.565,.744,f));
	float impact=max(0.,t-2.65);
	float speed=3.63*t;
	float gust=.57*sin(speed*1.3)+.21*cos(speed*.72)+.11*sin(1.86*speed);
	float swing=.087*exp(-impact*2.6)*sin(impact*9.24)+.041*gust;
	float sag=.073*air*free;
	vec3 p=VERTEX-NORMAL*.00365;
	p.x+=free*(air*.033*sin(speed+f*1.3)+.005*gust)+loose*.33*swing;
	p.y-=sag;
	p.z=mix(p.z,.095+.243*(p.z-.095),air);
	p.x+=air*free*.052;
	// Ближнее плечо петли запаздывает при переносе аппарата.
	float lag=air*smoothstep(.058,.178,f)*(1.-smoothstep(.243,.387,f));
	p+=vec3(.037,.0,.057)*lag;
	p+=vec3(.022,.0,.032)*air*smoothstep(.689,.832,f)*(1.-smoothstep(.88,.961,f));
	p.z+=loose*max(-.008,swing+.013);
	p.y-=(p.x+.069)*roll*min(1.,free*3.1);
	vec3 world=(MODEL_MATRIX*vec4(p,1.)).xyz;
	float height=.986-.091251*world.x+.0039;
	world.y=mix(max(world.y,height),world.y,smoothstep(.383,.395,world.z));
	VERTEX=transpose(mat3(MODEL_MATRIX))*(world-MODEL_MATRIX[3].xyz)+NORMAL*.00365;
}
void fragment() {
	float twist=sin(UV.x*691.+UV.y*12.566);
	ALBEDO=vec3(.817,.008,.013)*(.82+.18*twist);
	ROUGHNESS=.79;
	EMISSION=vec3(.177,.004,.005);
}
