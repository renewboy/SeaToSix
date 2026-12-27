shader_type spatial;
render_mode cull_disabled;
uniform float turn;
uniform float uncurl;
uniform float clock;
uniform vec3 crown;
uniform mat3 hull;

void vertex(){
	mat2 spin=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
	vec3 spoke=VERTEX;
	spoke.xy=spin*spoke.xy;
	float angle=UV2.x;
	float s=UV2.y;
	float sway=sin(11.*s+angle*5.-clock*4.3);
	float r=.255+.061*sin(7.*s+angle*3.-clock*2.);
	vec3 tendril=vec3(cos(angle)*r,-s*(.75+.19*cos(angle*3.)),sin(angle)*r);
	tendril.x+=.083*s*sway;
	tendril.z+=.056*sin(clock*2.9+angle+8.4*s)*s;
	tendril+=NORMAL*(.010-.0089*s);
	vec3 p=mix(spoke,crown+hull*tendril,uncurl);
	p.z+=.18*sin(uncurl*PI)*sin(s*PI);
	VERTEX=p;
}

void fragment(){
	float iridescent=.5+.5*sin(12.*UV2.y+clock*4.+3.*UV2.x);
	vec3 glint=vec3(.59,.951,1.)*(.81+.19*iridescent);
	ALBEDO=mix(vec3(.68,.67,.57),glint,uncurl);
	EMISSION=glint*(.12+.48*uncurl);
	METALLIC=.46*(1.-uncurl);
	ROUGHNESS=.44;
}
