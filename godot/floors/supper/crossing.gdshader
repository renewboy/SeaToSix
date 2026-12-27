shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform vec3 start;
uniform vec3 end;
uniform float reach;
uniform float rise;
uniform float clock;
uniform float strength;
uniform float width = .053;
uniform bool filament;
uniform vec3 tone = vec3(1.,.473,.119);
uniform float bow = -1.;
void vertex(){
	float t = UV.y*reach;
	float bank = 2.*UV.x-1.;
	vec3 p = mix(start,end,t);
	float swell = .005*sin(19.*t-clock*3.)*sin(PI*t);
	p.y += rise*sin(PI*t) + swell*(1.-abs(bank));
	vec3 lateral = normalize(vec3(end.z-start.z,.0,start.x-end.x));
	p += lateral * bank*width*(1.+.204*sin(10.*t+clock));
	p.y += .008*bank;
	VERTEX = p;
}
void fragment(){
	vec2 p=vec2(UV.x*2.-1.,UV.y*reach);
	float w=p.x+.23*sin(p.y*15.-clock*2.1);
	float k=p.x-.23*cos(p.y*9.-clock*1.6);
	float foam=sin(47.*p.y-5.*clock+11.*k)+cos(8.*w+sin(p.y*18.));
	float glint=smoothstep(.3,1.83,foam);
	float line=exp(-22.*abs(w-.31))+.82*exp(-13.*abs(k+.26));
	float edge=(1.-smoothstep(.42,1.,abs(p.x)))*smoothstep(.0,.054,UV.y)*(1.-smoothstep(.93,1.,UV.y));
	vec3 sea = mix(vec3(.085,.51,.64),vec3(1.,.878,.51),min(1.,line+.73*glint));
	ALBEDO = sea + vec3(.46,.75,.76)*glint*.53;
	if (filament) {
		ALBEDO = tone+vec3(.31,.613,.714)*(.5*glint+line+.31);
		float wake=exp(-abs(UV.y-bow)*21.);
		ALBEDO+=vec3(.49,.59,.81)*wake;
		edge+=.73*wake;
		edge += .46*exp(-abs(w)*5.);
	}
	ALPHA = edge*strength*min(1.,.53+.29*glint+.76*line);
}
