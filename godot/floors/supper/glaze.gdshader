shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform float tide;
uniform bool inside;
uniform float coast;
uniform sampler2D cliffs : source_color, repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
varying vec3 world;
void vertex(){
	p = VERTEX;
	if (inside && coast>.0) {
		float a = atan(p.z,p.x+.00001);
		float y = (.23+.15*sin(a*7.)+.07*sin(16.*a)+.036*sin(39.*a));
		VERTEX.y = mix(p.y,.121+(p.y-.121)*max(.03,y),coast);
		VERTEX.xz *= 1.+.022*sin(19.*a)*coast;
	}
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float line(float d, float r){
	float aa = min(0.001,max(fwidth(d)*.65,.00012));
	return 1.-smoothstep(r-aa,r+aa,abs(d));
}
float petal(vec2 q) {
	float a = atan(q.y,q.x+.00001);
	return 1.-smoothstep(.72,.81,length(q) - .22*cos(a*6.+.5));
}

void fragment(){
	float a = atan(p.z,p.x);
	float y = p.y;
	float turn = a/TAU;
	float brush = sin(89.*a+924.*y)*sin(270.*a-350.*y);
	float s = y + .00026*brush;
	vec3 indigo = mix(vec3(.051,.203,.46), vec3(.10,.41,.63), .40+.33*sin(a*39.+y*106.)+.14*brush);
	vec3 cream = vec3(.975,.976,.952);
	float ink = max(line(s-.128,.0018),line(s-.1215,.00068));
	ink = max(ink,max(line(s-.013,.0017),line(s-.007,.0011)));
	ink = max(ink,max(line(s-.045,.0011),line(s-.041,.0018)));
	float band = smoothstep(.047,.050,s)*(1.-smoothstep(.116,.118,s));
	vec2 wave = vec2(a*13.,(s-.056)*50.);
	float strand = s - .080 - .017*sin(wave.x);
	float vine = line(strand,.00155);
	ink = max(ink,band*vine);
	vec2 q = vec2((fract(turn*13.+.25)-.5)*3.0,(s-.079)*6.);
	vec2 medallion = vec2((fract(turn*13.+.5)-.5)*4.7,(s-.082)*2.52/.073);
	float bloom = petal(medallion);
	bloom *= smoothstep(.20,.26,length(medallion));
	float dot_ink = 1.-smoothstep(.098,.16,length(medallion));
	vec2 leaves = vec2(q.x*.65,q.y*5.5);
	float leaf = 1.-smoothstep(.10,.19,abs(leaves.x + .34*leaves.y) + .27*leaves.y*leaves.y);
	ink=max(ink,band*max(dot_ink,max(leaf,bloom)));
	float scallop = abs(sin(a*31.));
	ink=max(ink,band*line(s-.108-.004*scallop,.00086));
	ink=max(ink,band*line(s-.058+.004*scallop,.00086));
	if(inside){
		// Cobalt bands and layered hills on the inside face of the porcelain.
		float h = (s-.121)*61.;
		float x = (a+2.052)*7.7;
		float shore = .168+.077*sin(3.1*x)+.049*cos(5.27*x+.88)+.019*cos(x*13.);
		float ridge = .327+.092*cos(1.69*x)+.079*sin(4.38*x)+.031*sin(x*11.);
		float wet = smoothstep(.081,.123,h);
		float stain = (.53+.23*brush+.21*cos(41.*a));
		float islet = wet*(1.-smoothstep(shore-.009,shore+.01,h))*(.65+.23*stain);
		islet = max(islet,wet*(1.-smoothstep(ridge-.007,ridge+.016,h))*(.174+.193*stain));
		float ripple = abs(fract((h-.023*sin(6.*x))*29.)-.5);
		islet += .29*(1.-smoothstep(.012,.136,ripple))*smoothstep(.4,.87,stain)*(1.-smoothstep(.114,.235,h));
		float twig = .72+.115*sin(3.12*x);
		vec2 blossom = vec2((fract(x*.497-.26)-.5)*5.88,(h-twig)*7.9);
		float floral = petal(blossom)*smoothstep(.17,.29,length(blossom));
		float bud = 1.-smoothstep(.089,.158,length(blossom));
		float vine_line = line(h-twig,.008)*(1.-.75*smoothstep(.11,.56,sin(x*3.12)));
		float curl = line(h-.89+.035*abs(sin(x*9.34)),.006);
		float motif = max(max(bud,floral),max(curl,vine_line));
		float quiet = smoothstep(.32,.87,abs(x));
		ink = max(line(s-.1359,.00018),line(s-.1344,.000116));
		ink = max(ink,max(islet,motif)*(.13+.87*quiet));
		cream = mix(vec3(.655,.776,.888),vec3(1.,.972,.843),smoothstep(-.08,.8,h));
		cream += .021*brush;
	}
	if(!inside){
		float plaque = (1.-smoothstep(.698,.781,abs(a-1.341)))*smoothstep(.058,.069,s)*(1.-smoothstep(.099,.11,s));
		ink *= 1.-plaque;
	}
	float lip = line(y-.1367,.00072);
	vec3 gl = mix(cream,indigo,ink);
	gl = mix(gl,vec3(.96,.65,.22),lip);
	if (inside && coast>.0) {
		vec3 rock = texture(cliffs,vec2(a*8.,66.*s)).rgb;
		vec3 edge = mix(vec3(.163,.336,.396),vec3(.328,.439,.248),smoothstep(.123,.136,s));
		edge += .26*rock+.035*brush;
		edge += vec3(.65,.46,.22)*lip*.52;
		gl = mix(gl,edge,coast);
	}
	vec3 norm = normalize(n);
	vec3 ray = reflect(normalize(world-CAMERA_POSITION_WORLD),norm);
	float sky = smoothstep(-.1,.8,ray.y);
	float glint = pow(max(0.,dot(ray,normalize(vec3(.45,.31,-.89)))),54.);
	float strip = 1.-smoothstep(0.,.09,abs(ray.x+.15));
	float bounce = smoothstep(.012,.053,y);
	float ground = smoothstep(.009,.13,s);
	gl *= mix(vec3(.67,.725,.83),vec3(1.,.98,.93),ground);
	gl *= (.896+.104*cos(a+2.08));
	ALBEDO = gl * mix(.44,1.,bounce);
	EMISSION = vec3(.14,.16,.21)*sky*(.24+.76*strip)+vec3(.61,.43,.21)*glint;
	if(inside){ EMISSION += gl * vec3(.089,.104,.091); }
	EMISSION += gl * (.087+.21*bounce)+ink*vec3(.051,.162,.25)*tide;
}
void light(){
	DIFFUSE_LIGHT += .55*max(0.,dot(NORMAL,LIGHT))*LIGHT_COLOR*ALBEDO*ATTENUATION/PI;
}
