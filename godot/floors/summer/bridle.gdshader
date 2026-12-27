shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float clock;
uniform float phase;
uniform float tight;
uniform vec3 span;

void vertex(){
	float t=UV.y;
	vec3 axis=normalize(span+vec3(0.,.001,0.));
	vec3 side=normalize(cross(axis,abs(axis.x)>.83 ? vec3(0.,0.,1.) : vec3(1.,0.,0.)));
	vec3 across=cross(side,axis);
	vec3 tip=t*span+sin(t*PI)*vec3(.076*sin(phase+3.1*t+clock*1.5),-.18,.07*cos(phase+2.*t+clock))*(1.-.79*tight);
	VERTEX=tip+side*VERTEX.x+across*VERTEX.z;
}

void fragment(){
	ALBEDO=mix(vec3(.56,.266,.15),vec3(1.,.79,.39),.49+.44*cos(phase+UV.y*8.-clock));
}
