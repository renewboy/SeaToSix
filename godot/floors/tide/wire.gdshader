shader_type spatial;
render_mode cull_disabled;
uniform vec2 pulse;
uniform vec3 load;
varying float light;
void vertex() {
	float u=clamp(VERTEX.x/4.08+.5,0.,1.);
	float dt=max(0.,pulse.y-.34*abs(u-pulse.x));
	VERTEX.y+=.052*sin(19.*dt)*exp(-dt*3.7)*sin(PI*u);
	float pin=clamp(load.x,.025,.975);
	VERTEX.y+=min(u/pin,(1.-u)/(1.-pin))*load.y;
	light=load.z*exp(-42.*(u-pin)*(u-pin));
}
void fragment() {
	ALBEDO=COLOR.rgb;
	EMISSION=vec3(.11,.83,.92)*light;
	ROUGHNESS=.62;
}
