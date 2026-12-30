shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// Эффекты находятся на рабочей оси инструмента. За стеной не рисуется
// отдельное пятно, горячая струя и её пар принадлежат одному мешу.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float time_in_shot=0.;
uniform float age=0.;
uniform float light=1.;
uniform bool acoustic=false;
varying vec3 local_p;
varying float shape;
void vertex() {
	local_p=VERTEX;
	shape=mod(round(UV2.x),32.);
	if(acoustic) {
		float a=atan(VERTEX.z,VERTEX.x);
		float phase=a*7.-time_in_shot*18.;
		float ripple=(.003+.002*sin(a*12.+time_in_shot*32.))*sin(phase);
		VERTEX.xz*=1.+ripple;
		VERTEX.y+=.0019*cos(phase*1.78);
	} else {
		float t=VERTEX.y;
		float edge=shape==2.?1.:.22;
		float phase=t*26.-time_in_shot*38.;
		VERTEX.xz*=1.+sin(phase)*.058+sin(phase*2.7)*.037;
		VERTEX.xz+=vec2(sin(phase*.66),cos(phase*.7))*.021*t*edge;
	}
}

void fragment() {
	vec3 p=local_p;
	float envelope=smoothstep(.00,.155,age)*(1.-smoothstep(.72,1.,age));
	float flicker=.86+.14*cos(time_in_shot*61.);
	float opacity=0.;
	vec3 color=vec3(0.);
	if(acoustic) {
		float radial=length(p.xz);
		float a=atan(p.z,p.x);
		float chime=.83+.17*sin(a*6.-time_in_shot*22.);
		if(shape==3.) {
			float d=abs(radial-.098);
			float field=1.-smoothstep(.001,.024,d);
			opacity=field*field*.22;
			color=vec3(.038,.41,.58);
		} else {
			float hot=abs(dot(normalize(NORMAL),normalize(VIEW)));
			float magnitude=clamp(UV2.y,.35,.92);
			opacity=magnitude*(.53+.47*hot);
			color=mix(vec3(.035,.55,.68),vec3(.65,1.,.98),hot*hot);
		}
		opacity*=envelope*chime;
	} else {
		float t=p.y;
		vec2 noise=texture(noise_tex,p.xz*4.4+vec2(t*.48-time_in_shot*1.51,t*1.67-time_in_shot*2.7)).rb;
		float edge=smoothstep(.0,.11,t)*(1.-smoothstep(.77,1.08,t));
		float hot=abs(dot(normalize(NORMAL),normalize(VIEW)));
		if(shape==2.) {
			float plume=1.-smoothstep(.01,.12,abs(t-.91));
			float soft=smoothstep(.04,.64,hot);
			opacity=plume*soft*clamp(noise.x*.86+noise.y*.35-.36,0.,.70)*.224;
			color=vec3(.22,.26,.31);
		} else if(shape==1.) {
			opacity=.24*edge*(.54+.81*noise.x);
			color=vec3(.64,.36,.076);
		} else {
			opacity=edge*(.42+.41*hot+.25*noise.x);
			float white=clamp((1.-t)*.48+noise.x*.16+.32*hot,.03,1.);
			color=mix(vec3(1.,.18,.012),vec3(1.,.91,.54),white);
			color=mix(vec3(.14,.61,1.),color,smoothstep(.015,.205,t));
		}
		opacity*=envelope*flicker;
	}
	ALBEDO=color*(.89+.11*light);
	ALPHA=clamp(opacity,.0,.96);
}
