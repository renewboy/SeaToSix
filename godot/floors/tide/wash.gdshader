shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D water : filter_linear_mipmap,repeat_enable;
uniform vec2 air;
uniform float landed = 1.;
varying vec3 path;

void vertex(){
	path=VERTEX;
}
void fragment() {
	vec2 p=path.xz;
	vec2 q=p*vec2(.57,.91);
	q+=.036*vec2(sin(p.y*7.+air.x),sin(p.x*5.+air.x*2.));
	vec2 chop=texture(water,q*.76+air.x*vec2(.019,-.023)).xy-.5;
	vec2 detail=texture(water,p*1.47+air.x*vec2(.041,.033)).xy-.5;
	float pools=length((p-vec2(-.40,.49))*vec2(.44,1.13));
	float tide=.83+chop.x*.24+detail.x*.07+.057*sin(3.2*p.x-air.x*1.71)-.14*air.y;
	float margin=tide-pools;
	float wet=smoothstep(-.055,.068,margin);
	float line=1.-smoothstep(.003,.031,abs(margin-.012));
	float glint=smoothstep(.16,.31,chop.y+.48*detail.x);
	vec3 sea=mix(vec3(.041,.291,.372),vec3(.061,.643,.742),clamp(.55+chop.r+detail.g*.22,0.,1.));
	sea+=vec3(.741,.74,.63)*glint;
	sea=mix(sea,vec3(.986,.98,.866),.65*line);
	ALBEDO=sea;
	ALPHA=landed*(.62*wet+.22*line)*smoothstep(-.032,.061,p.y)*(1.-.44*air.y);
}
