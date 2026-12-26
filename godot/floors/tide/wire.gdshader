shader_type spatial;
render_mode cull_disabled;
uniform vec2 pulse;
void vertex() {
	float u=clamp(VERTEX.x/4.08+.5,0.,1.);
	float dt=max(0.,pulse.y-.34*abs(u-pulse.x));
	VERTEX.y+=.052*sin(19.*dt)*exp(-dt*3.7)*sin(PI*u);
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.62;
}
