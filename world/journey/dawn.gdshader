shader_type sky;

// Просвет в облаках за хребтом. Свет на снегу холоднее нижней кромки облаков.
float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1273,.1319));
	v+=dot(v,v.yzx+17.17);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 uv) {
	vec2 cell=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
			mix(hash(cell+vec2(0.,1.)),hash(cell+1.),f.x),f.y);
}
void sky() {
	vec3 d=EYEDIR;
	float h=max(d.y,0.);
	float s=clamp(dot(d,normalize(vec3(-.687,.236,.689))),0.,1.);
	vec3 grey=vec3(.615,.715,.875);
	vec3 apricot=vec3(2.47,.815,.289);
	vec3 sunset=mix(grey,apricot,.13+.75*pow(s,5.));
	vec3 high=vec3(.021,.116,.3);
	vec3 col=mix(sunset,high,smoothstep(.04,.62,h));
	if (h>.0) {
		vec2 layer=vec2(d.x+.32*d.z,h+.08*d.z);
		vec2 q=layer*vec2(3.47,15.77);
		float band=noise2(q*.73);
		q+=vec2(.34*band,1.58*band);
		float cloud=.418*noise2(q)+.3*noise2(q*2.35)+.17*noise2(q*5.2)+.087*noise2(q*12.7)+.033*noise2(q*28.3);
		float filaments=smoothstep(.438,.712,cloud);
		float rim=filaments*(1.-smoothstep(.495,.63,cloud));
		vec3 mass=mix(col*.436+vec3(.047,.075,.106),vec3(.065,.13,.243),.39);
		vec3 edge=vec3(1.83,.75,.32)*rim*(.03+.74*pow(s,3.));
		col=mix(col,mass,smoothstep(.07,.22,h)*filaments*.77)+edge;
		vec2 grain=layer*213.;
		float stars=smoothstep(.995,1.,hash(floor(grain)));
		stars*=1.-smoothstep(.035,.46,length(fract(grain)-.5));
		col+=stars*smoothstep(.24,.62,h)*(.83-.71*filaments);
	}
	col+=vec3(1.,.616,.263)*(.43*pow(s,21.)+.51*pow(s,186.)+2.55*smoothstep(.99951,.99991,s));
	COLOR=col;
}
