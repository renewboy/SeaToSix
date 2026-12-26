shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float sun;
uniform float dusk;
varying vec3 p;
varying vec3 eye;
void vertex(){
	p=VERTEX;
	eye=CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(p,1.)).xyz;
}
void fragment(){
	vec2 edge=min(UV,1.-UV);
	float film=texture(salt,p.xy*vec2(3.1,.463)).r;
	float bead=texture(salt,p.xy*3.4).g;
	float sweep=smoothstep(.67,.76,film+.046*bead);
	float jamb=1.-smoothstep(.0,.058,min(edge.x,edge.y));
	vec2 q=p.xy-vec2(.179,.462);
	float r=length(q);
	float flare=exp(-abs(q.y+.059*q.x)*142.)*exp(-abs(q.x)*9.);
	float ring=exp(-abs(r-.078+.001*bead)*552.);
	float caustic=pow(max(0.,sin(92.*r-5.*clock+2.4*film)),4.)*exp(-r*8.);
	float streak=exp(-abs(p.x+.31*p.y+.179)*37.);
	ALBEDO=mix(vec3(.41,.571,.638),vec3(1.,.92,.611),max(streak,sun));
	ALBEDO=mix(ALBEDO,vec3(.039,.089,.193),dusk);
	ALPHA=.044+.489*dusk+.049*bead+.218*sweep+.186*streak+.104*jamb+sun*(.43*flare+.4*ring+.29*caustic);
}
