shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap;
uniform int design;
uniform vec3 tint : source_color;
uniform vec2 air;
varying vec3 fold;

float thread(float d, float w) {
	float aa=clamp(fwidth(d),.008,.061);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
float segment(vec2 p,vec2 a,vec2 b) {
	vec2 ab=b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));
}
float crest(vec2 p) {
	float stroke=0.;
	if(design==0) {
		float angle=atan(p.y,p.x+.0001);
		stroke=thread(length(p)-.52,.061);
		stroke+=thread(sin(5.*angle)*length(p),.065)*step(length(p),.52);
		stroke+=thread(length(p),.12);
	} else if(design==1) {
		float wing=abs(p.x);
		float wingtip=.47-.67*wing+.132*sin(5.*wing);
		stroke=step(wing,.7)*smoothstep(-.015,.02,wingtip-abs(p.y+.14));
		stroke+=thread(segment(p,vec2(0.,.12),vec2(.16,.72)),.047);
	} else if(design==2) {
		vec2 q=vec2(abs(p.x),p.y);
		stroke=thread(segment(q,vec2(0.,.19),vec2(.23,-.146)),.066);
		stroke+=thread(segment(q,vec2(.21,-.146),vec2(.59,-.21)),.066);
		stroke+=thread(segment(p,vec2(-.55,.42),vec2(.52,.42)),.035);
	} else {
		stroke=thread(length(p-vec2(0.,.115))-.403,.065);
		stroke+=thread(length((p-vec2(.2,-.45))*vec2(.66,1.)),.137);
		stroke+=thread(segment(p,vec2(-.02,-.31),vec2(-.143,-.52)),.04);
	}
	return clamp(stroke,0.,1.);
}

void vertex() {
	float v=UV.y;
	float t=air.x*3.15+float(design)*.76;
	float gust=sin(t-4.5*v+UV.x*.9)+.36*sin(2.15*t+v*4.3);
	float weight=v*v*air.y;
	VERTEX.y*=air.y;
	VERTEX.z+=.087*weight*(1.+.62*gust);
	VERTEX.x+=.028*weight*gust;
	VERTEX.y+=.022*weight*(1.+sin(t+UV.x*4.42));
	fold=VERTEX;
}

void fragment() {
	vec2 p=(UV-.5)*vec2(2.,3.26);
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=n*sign(dot(VIEW,n));
	vec2 d=min(UV,1.-UV);
	float weave=texture(fabric,UV*vec2(.58,.95)).r;
	float edge=thread(min(d.x,d.y*1.53)-.078,.012);
	float stitch=step(0.,sin(2.*TAU*(UV.x*7.+UV.y*11.)));
	float mark=crest(p+vec2(0.,.084));
	vec3 print=mix(tint,vec3(.986,.85,.58),max(mark,.81*edge*stitch));
	print*=.82+.27*weave+.11*sin(19.*fold.z);
	ALBEDO=print;
	EMISSION=.27*print;
	ROUGHNESS=.92;
}
