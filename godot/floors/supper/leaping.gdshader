shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// Cubic crest shared with the leader and the silver fish behind it.
uniform vec3 source;
uniform vec3 crest;
uniform vec3 aim;
uniform vec3 end;
uniform vec3 tint;
uniform float progress;
uniform float power;

void vertex() {
	float u=UV.y;
	float k=1.-u;
	float side=2.*UV.x-1.;
	vec3 p=source*k*k*k+3.*crest*k*k*u+3.*aim*k*u*u+end*u*u*u;
	vec3 dp=(crest-source)*k*k+2.*(aim-crest)*k*u+(end-aim)*u*u;
	float width=.014+.022*power+.006*sin(22.*u-11.*progress);
	vec3 right=normalize(cross(dp,vec3(.0,.31,.946)));
	VERTEX=p+right*width*side;
}

void fragment() {
	float v=UV.y;
	float w=2.*UV.x-1.;
	float tail=progress-v;
	float edge=smoothstep(.0,.05,tail)*(1.-smoothstep(.21,.58,tail));
	float foam=cos(59.*v-13.*progress+3.21*w)+.51*sin(31.*v+3.2*w);
	float spot=smoothstep(.48,1.46,foam);
	float a=w-.26*sin(v*13.+progress*5.8);
	float b=w+.25*cos(v*32.-progress*13.);
	float core=exp(-abs(a)*29.)+.64*exp(-abs(b)*51.);
	float sparkle=pow(max(0.,cos(197.*v+17.*w-28.*progress)),8.);
	float mist=exp(-abs(w)*3.8)*(.26+.31*spot+.39*sparkle);
	ALBEDO=mix(tint,vec3(.95,1.,.92),.46*spot+.27*core);
	ALPHA=(mist+core*(.53+sparkle))*edge*(.63+.54*power);
}
