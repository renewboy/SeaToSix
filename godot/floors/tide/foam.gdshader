shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float time;
uniform float pulse;
varying vec3 pos;
void vertex() {
	vec3 p=VERTEX;
	p.y+=.018*sin(time*3.8-12.*p.x)+.006*cos(time*8.9+p.z*27.-p.x*37.);
	p.z+=.01*sin(time*3.2+p.y*15.0);
	pos=p;
	VERTEX=p;
}
void fragment() {
	vec3 p=pos;
	float t=time;
	float q=UV.x;
	float rim=pow(1.-abs(dot(VIEW,normalize(NORMAL))),2.);
	float swash=UV.y+.043*sin(t*3.+q*23.)+.021*sin(t*1.9+q*72.);
	float curl=sin(q*11.7-1.93*t+3.2*swash);
	float flow=sin(28.*swash+curl*1.41+sin(15.*q+t*2.));
	vec3 sea=mix(vec3(.017,.213,.341),vec3(.019,.707,.817),smoothstep(.04,.86,swash));
	sea+=vec3(.086,.222,.182)*smoothstep(.65,.98,flow);
	float glaze=.56*rim+.41*smoothstep(.92,1.,flow)+smoothstep(.78,.87,swash);
	sea=mix(sea,vec3(.935,1.,.913),clamp(glaze,0.,1.));
	sea+=vec3(.09,.16,.13)*pulse;
	ALBEDO=sea;
}
