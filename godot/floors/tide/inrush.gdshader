shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform vec2 tide; // seconds, crest distance along the quay
varying vec3 path;
varying float peak;

void vertex() {
	vec3 p=VERTEX;
	float apron=smoothstep(.338,.459,UV.x);
	float head=tide.y-UV.x;
	float crest=exp(-pow(abs(head-.024)*17.,2.));
	float edge=1.-smoothstep(.08,.995,abs(UV.y));
	float curl=.021*sin(11.*UV.y+37.*UV.x-11.*tide.x)+.039*cos(23.*UV.x+5.*tide.x);
	peak=crest*(.85+.19*edge);
	float cap=(.52-.31*apron+curl)*peak*edge;
	p.y=mix(p.y-.121,.019,apron)+cap;
	p.y+=.028*edge*(1.+.61*sin(14.*UV.y+74.*UV.x+3.8*tide.x));
	path=p;
	VERTEX=p;
}
void fragment() {
	vec2 flow=UV*vec2(9.6,.721)-vec2(tide.x*.65,.0);
	vec2 grain=texture(water,flow).rg-.5;
	vec2 foam=texture(water,flow*vec2(1.9,1.24)+tide.x*.13).rg-.5;
	float edge=.879-abs(UV.y)+grain.x*.26+.11*foam.x;
	float head=tide.y-UV.x+.017*grain.r-.02*UV.y*UV.y;
	float lip=1.-smoothstep(.002,.034,head);
	float line=1.-smoothstep(.01,.136,abs(edge));
	float bubble=smoothstep(.172,.344,.61*grain.x+.96*foam.y);
	float depth=.5+.19*sin(22.*path.z+tide.x)+grain.y*.62+foam.r*.41;
	vec3 sea=mix(vec3(.025,.271,.382),vec3(.067,.679,.693),clamp(depth,0.,1.));
	float white=clamp(.67*lip+.82*line+.53*bubble+peak*(.5+foam.r),0.,1.);
	float back=smoothstep(2.19,3.28,tide.x);
	float wet=smoothstep(-.019,.015,head)*smoothstep(-.019,.053,edge);
	wet*=1.-smoothstep(.06,.35,head-.181);
	wet*=1.-smoothstep(1.,1.39,UV.x+back*.81);
	ALBEDO=mix(sea,vec3(.943,.999,.942),white);
	ALPHA=wet*(.77+.21*white-.42*smoothstep(.027,.22,head));
}
