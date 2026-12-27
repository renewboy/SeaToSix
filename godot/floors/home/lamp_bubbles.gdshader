shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_add;
uniform float clock;
uniform float tide;
uniform float gust;
uniform vec3 seed_point;
varying float alpha;
varying float seed;
void vertex(){
	float tag=float(INSTANCE_ID);
	seed=fract(tag*.61803398);
	float v=fract(seed+clock*(.087+.057*fract(tag*.2357)));
	float a=tag*2.317+v*2.21;
	vec3 p=vec3(1.16*cos(a),1.01+v*1.22,.83+1.35*fract(tag*.094));
	p.x+=gust*.111*sin(v*PI)+.091*cos(tag+clock*1.7);
	p=mix(seed_point,p,smoothstep(.0,.39,v));
	float radius=(.005+.016*pow(seed,4.))*smoothstep(.0,.11,v);
	alpha=smoothstep(.015,.21,v)*(1.-smoothstep(.63,.99,v))*tide;
	VERTEX=p+VERTEX*radius;
}
void fragment(){
	vec2 q=(UV-.5)*2.;
	float edge=length(q);
	float rim=exp(-18.*abs(edge-.81));
	float fleck=exp(-8.*length(q+vec2(.38,.42)));
	vec3 hue=mix(vec3(.54,.911,1.),vec3(.992,.812,.54),seed);
	ALBEDO=hue;
	ALPHA=alpha*(.51*rim+1.27*fleck+.081*(1.-smoothstep(.0,.93,edge)));
}
