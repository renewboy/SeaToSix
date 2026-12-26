shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float tide;
varying vec3 cotton_normal;
varying vec2 flat_pattern;

void vertex(){
	float drop = smoothstep(.03,.94,UV.y);
	float gust = sin(clock*2.4+UV.y*6.2+UV.x*2.1);
	float pleat = sin(UV.x*29.+4.1*UV.y+gust*.93);
	float crease = cos(UV.x*47.+UV.y*5.7-clock*.46);
	VERTEX.z += drop*(.14*gust+.059*crease+.057*pleat);
	VERTEX.y += drop*drop*.137*sin(clock*2.6+UV.x*6.);
	VERTEX.x -= drop*.17*gust;
	cotton_normal = normalize(NORMAL+vec3(-.41*drop*crease,.29*drop*pleat,0.));
	flat_pattern = VERTEX.xy*vec2(100.,-100.)+vec2(6.9*drop*gust,0.);
}

float ridge(float d,float width) {
	return 1.-smoothstep(.25*width,width+.72,abs(d));
}
void fragment(){
	vec2 p = flat_pattern;
	vec2 st = p*.0028;
	float grain = texture(fabric,st).r-.697;
	vec2 twist = texture(weave,st).xy-.5;
	vec3 n = normalize(cotton_normal+vec3(twist*.83,0.));
	float side = min(UV.x,1.-UV.x);
	float edge = min(min(UV.y,1.-UV.y)*438.,side*368.);
	float rib = max(1.-smoothstep(10.,13.,edge),ridge(edge-17.,1.1));
	float rays = sin(p.x*.088+p.y*.024+sin(p.y*.068+clock*.62));
	float gather = sin(18.*atan((abs(p.x)-142.)/(48.+p.y)))*exp(-p.y*.013);
	float light = smoothstep(-.55,.92,dot(n,normalize(vec3(.66,.56,.34)))+.096*rays+.24*gather);
	vec3 base = mix(vec3(.638,.6,.667),vec3(1.,.913,.825),light);
	base += .074*smoothstep(.49,.92,light)+grain*1.58+.027*rays;
	base *= 1.-.21*exp(-length(vec2(abs(p.x)-142.,p.y-4.))*.063);
	base *= 1.-.17*rib-.135*ridge(edge-12.,1.1)+.093*ridge(edge-13.8,1.1);
	base += .096*ridge(edge-7.,.9)*step(.32,fract((p.x+p.y)*.215));
	float front = step(0.,UV2.x);
	float placket = front*smoothstep(78.,95.,p.y);
	float x = abs(p.x);
	base *= 1.+placket*(.06*ridge(x,12.)-.23*ridge(x-9.,1.3)+.063*ridge(x-11.,1.2));
	vec2 button = vec2(p.x,mod(p.y-94.,66.)-33.);
	float hole = length(vec2(abs(button.x)-1.9,button.y));
	base = mix(base,vec3(.32,.42,.47),placket*ridge(length(button)-5.5,1.8)*.77);
	base = mix(base,vec3(.994,.938,.808)-.47*ridge(hole,1.),placket*(1.-smoothstep(4.,6.,length(button))));
	// The same little embroidered sail as on the first shirt.
	vec2 sail = p-vec2(69.,186.);
	float mast = (1.-smoothstep(18.,19.,abs(sail.x-.28*sail.y)+.42*(sail.y+30.)))*step(-30.,sail.y)*step(sail.y,0.);
	float hull = (1.-smoothstep(24.,25.,abs(sail.x)+.93*sail.y))*step(3.,sail.y)*step(sail.y,11.);
	base = mix(base,vec3(.98,.72,.39)+.07*sin(sail.y*2.9),mast*front*.91);
	base = mix(base,vec3(.19,.39,.49),hull*front);
	float inside = 1.-front;
	base *= 1.-.39*inside;
	float route = (p.x+264.)/355.+(146.-p.y)/409.;
	float distance_to_pass = abs(route-tide+.30);
	float wet = (1.-smoothstep(.21,.64,distance_to_pass))*(1.-smoothstep(139.,239.,p.y));
	wet *= (1.-smoothstep(65.,141.,p.x))*smoothstep(-.4,.0,tide);
	float flux = sin(p.x*.033-p.y*.054-clock*5.+sin(p.y*.093));
	base = mix(base,vec3(.23,.68,.77)+.17*light+.13*exp(-7.*abs(flux)),wet*.63);
	ALBEDO = clamp(base,vec3(.0),vec3(1.));
	ALPHA = 1.-front*wet*.49;
}
