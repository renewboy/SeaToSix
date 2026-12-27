shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never;
uniform vec2 drop; // warmth, time
varying vec3 radial;

void vertex() {
	radial=NORMAL;
	float neck=smoothstep(-.17,1.,VERTEX.y);
	VERTEX.xz*=1.-.67*neck;
	VERTEX.y*=1.+.45*neck+.035*sin(drop.y);
}

void fragment() {
	vec3 n=normalize(radial);
	float rim=smoothstep(.47,.99,1.-n.z);
	float caustic=pow(max(.0,dot(n,normalize(vec3(.32,-.8,.41)))),6.);
	float glint=pow(max(.0,dot(n,normalize(vec3(-.37,.54,.69)))),21.);
	vec3 cool=mix(vec3(.014,.46,.63),vec3(.51,.986,1.),caustic);
	vec3 warm=mix(vec3(1.,.45,.05),vec3(1.,.987,.53),caustic);
	vec3 dye=mix(cool,warm,drop.x);
	ALBEDO=mix(dye,vec3(.92,1.,1.),rim)+glint*(.94+.22*sin(drop.y));
	ALPHA=.77+.18*rim+.05*drop.x;
}
