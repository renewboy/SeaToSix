shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weather : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D imprint : filter_linear,repeat_disable;
uniform vec4 swell;
varying vec3 metal;
varying float curl;
varying float water;

float bump(float v) { return exp(-v*v); }
vec3 fold(vec3 p) {
	float x = p.x;
	float y = p.y;
	float edge = smoothstep(0.,.39,1.895-abs(x));
	float force = swell.z;
	float roll = 1.-smoothstep(0.0,1.28,y);
	float bent = roll*edge*(.123+.29*force)*bump((x+.54)*.93);
	float pulse = edge * bump((x-swell.x)*1.81);
	float wave = pulse*(.12+.37*force)*bump((y-swell.y+.039)*2.75);
	float concertina = .025*force*edge*sin(26.*y-8.3*swell.w)*bump((y-swell.y+.13)*2.84);
	p.y += 0.62*bent + wave*.45;
	p.z += .096*edge + .47*bent + wave*.45 + concertina;
	return p;
}

float print_mark(vec2 q) {
	float r = length(q);
	float circle = 1.-smoothstep(.011,.017,abs(r-.389));
	float sun = (1.-smoothstep(.185,.193,length(q-vec2(.025,.034))))*smoothstep(.003,.014,q.y);
	float swell_line = 0.;
	for(int i=0;i<3;i++) {
		float path=q.y+.074+.072*float(i)+.023*sin(q.x*23.+float(i));
		swell_line=max(swell_line,1.-smoothstep(.008,.016,abs(path)));
	}
	return max(max(circle,sun),swell_line*(1.-smoothstep(.292,.307,r)));
}

void vertex() {
	metal = VERTEX;
	vec3 p=fold(metal);
	vec3 dx=fold(metal+vec3(.001,0.,0.))-p;
	vec3 dy=fold(metal+vec3(0.,.001,0.))-p;
	NORMAL=normalize(cross(dx+vec3(0,0,-NORMAL.x*.001),dy+vec3(0,0,-NORMAL.y*.001)));
	curl = p.y-metal.y;
	water = p.z-metal.z;
	VERTEX=p;
}

void fragment() {
	vec2 p=metal.xy;
	vec3 grain=texture(weather,p*.72).rgb;
	float drip=texture(weather,p*vec2(2.73,.32)).r;
	float rough=texture(weather,p*3.79).r;
	float stains=.44*grain.r+.35*drip+.23*rough;
	float watermarks=texture(weather,p*vec2(.573,.187)+.164*grain.gr).r;
	float ends=smoothstep(1.48,1.88,abs(p.x))+.45*(1.-smoothstep(.08,.52,p.y));
	float age=smoothstep(.538,.666,stains+.51*(watermarks-.48)+.038*ends);
	float seam=min(UV.y,1.-UV.y);
	float band=1.0-smoothstep(.014,.061,seam);
	float top=1.-smoothstep(.70,1.,UV.y);
	float fold=1.-.13*band+.036*top;
	float y=p.y-curl*.39-.068*swell.z*sin(p.x*3.4+swell.w*1.5);
	float d=y-1.235;
	float stripe=1.-smoothstep(.248,.259,abs(d));
	float edge=1.-smoothstep(.012,.018,abs(abs(d)-.309));
	float fine=1.-smoothstep(.008,.014,abs(abs(d)-.365));
	float live=swell.z*smoothstep(.04,.41,water);
	vec3 faded=mix(vec3(.398,.589,.585),vec3(.852,.779,.614),smoothstep(.07,2.55,p.y));
	vec3 cool=mix(vec3(.055,.235,.329),vec3(.067,.583,.643),smoothstep(-.27,.24,d));
	vec3 paint=mix(faded,cool,max(max(stripe,edge),.67*fine));
	float emboss=print_mark(p-vec2(-1.045,2.118));
	paint=mix(paint,vec3(.18,.377,.387),emboss*clamp(.592+.481*rough-.51*drip,.05,.73));
	vec2 address=(p-vec2(.475,2.116))*vec2(1./2.486,-1./.43)+.5;
	float letters=texture(imprint,address).a;
	float offset=texture(imprint,address-vec2(.003,.021)).a;
	paint=mix(paint,vec3(.959,.873,.661),offset*.82);
	paint=mix(paint,mix(vec3(.044,.208,.237),vec3(.069,.31,.32),rough),letters*(1.-.27*age));
	paint*=.82+.26*grain.r+.091*drip;
	float bare=smoothstep(.51,.73,age+.19*band);
	paint=mix(paint,vec3(.508,.255,.136)*(.78+.35*rough),bare*.58);
	paint*=fold*(.76+.24*smoothstep(.0,.076,1.879-abs(p.x)));
	float ripples=abs(sin(10.4*p.x+10.*p.y+1.93*sin(p.x*4.7+swell.w*1.8))*cos(p.y*13.+swell.w+p.x*3.47));
	float gleam=(1.-smoothstep(.0,.076,ripples))*(.33+rough*.84);
	float wake=live*bump((p.y-swell.y)*1.75);
	ALBEDO=paint*(.90-.18*wake);
	METALLIC=.26+.25*bare;
	ROUGHNESS=.55+.14*grain.g;
	EMISSION=paint*vec3(.13,.16,.16)+vec3(.011,.222,.244)*wake+vec3(.211,.456,.455)*wake*gleam;
}
