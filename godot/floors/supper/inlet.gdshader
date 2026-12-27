shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform vec2 hull;
uniform vec3 port;
uniform float coast;
uniform vec2 current;
uniform vec2 red;
uniform float sun;
uniform vec2 seams;
uniform float start_z;
uniform float hoist;
uniform vec2 boil;
uniform float heat;
varying vec2 p;

void vertex() {
	// Continue beyond the curved shoreline into the outer bay, keeping the
	// dense centre of the grid under the boat and the working utensils.
	vec2 bound = max(abs(VERTEX.xz)-vec2(10.,7.),vec2(0.));
	VERTEX.xz += sign(VERTEX.xz)*bound*bound*vec2(5.,1.3);
	VERTEX.y -= smoothstep(.0,3.8,bound.y)*1.31;
	p = VERTEX.xz;
	vec2 q = p - hull;
	VERTEX.y += .031*sin(3.1*p.y + p.x - clock*2.)
		+ .019*sin(4.7*p.x + p.y + clock*2.8)
		+ (.052+.052*length(current))*sin(length(q)*11.-clock*4.5-dot(current,q)*2.)*exp(-length(q)*1.8);
}

float bell(float x) { return exp(-x*x); }

void fragment() {
	vec2 drift = vec2(.012,-.029)*clock;
	vec4 a = texture(waves,p*.054+drift)-.5;
	vec4 b = texture(waves,p*vec2(.135,.24)-drift*.81+a.xy*.082)-.5;
	vec4 c = texture(waves,p*vec2(.52,.69)+drift*1.18+b.xy*.138)-.5;
	vec2 slope = a.xy+.53*b.xy+.27*c.xy;
	vec2 q = p+slope*vec2(.6,.24);
	float foam = .5+a.b+.39*b.b+.16*c.b;
	float spark = smoothstep(.63,.93,foam+b.a*.56);
	float rim = length(q*vec2(.081,.148));
	vec3 sea = mix(vec3(.039,.232,.365),vec3(.163,.64,.649),clamp(foam,0.,1.));
	vec3 soup = mix(vec3(.45,.157,.04),vec3(.92,.514,.169),foam);
	sea = mix(sea,soup,.58*smoothstep(.73,1.,rim)*(1.-coast));
	sea += .097*b.a + .107*c.b;
	float shade = smoothstep(3.8,4.7,length(q-vec2(5.8,-3.7)));
	sea *= mix(.48+.52*sun,1.,shade);
	sea *= 1.-.36*bell((q.x+.29)*2.)*(1.-hoist);
	// Oils form golden rings on the broth. The little ship interrupts them.
	vec2 bead = q*1.19+b.xy*.24;
	vec2 cell = floor(bead);
	float radius = .08+.23*fract(sin(dot(cell,vec2(42.6,171.81)))*2193.5);
	float oil = length(fract(bead)-.5)-radius;
	float fringe = max(fwidth(oil),.018);
	float spots = .52*bell(oil/fringe)+.18*(1.-smoothstep(-fringe,fringe,oil));
	sea += vec3(.75,.47,.16)*spots*max(.08,smoothstep(.51,.93,rim))*(1.-.91*coast);
	vec2 d = q-hull;
	float reflection = smoothstep(0.,.22,d.y)*(1.-smoothstep(1.27,1.88,d.y));
	reflection *= 1.-smoothstep(.43,.69,abs(d.x)+.27*d.y);
	sea = mix(sea,mix(vec3(1.,.84,.60),vec3(1.,.34,.07),bell(13.*(d.y-.52))),reflection*.52);
	sea *= 1.-.8*bell(length(d*vec2(1.33,3.9)));
	float swell = sin(length((p-hull)*vec2(.73,1.)+slope*.1)*17.-clock*4.5);
	sea += vec3(.64,.95,1.)*(.48*max(0.,swell)*exp(-length(d)*1.21)+.16*spark);
	vec2 r = q-red;
	sea += vec3(.98,.52,.24)*max(0.,sin(length(r)*19.-clock*5.))*exp(-length(r)*3.);
	float boil_r = length(q-boil);
	sea += vec3(1.,.56,.18)*(.54+heat)*exp(-boil_r*.79)*max(0.,sin(boil_r*14.-clock*7.));
	float ray = exp(-abs(.68*q.x+.14*q.y-2.31)*1.6)*(.32+.68*sun);
	// The two halves of the gold track share an endpoint only at the right angle.
	float track = p.x<4. ? mix(start_z,seams.x,smoothstep(1.24,4.,p.x))
		: mix(seams.y,-1.41,smoothstep(4.,6.45,p.x));
	float split = p.y-track+.13*slope.y;
	float seam = bell(split*4.8)
		*smoothstep(1.14,1.48,p.x)*(1.-smoothstep(6.37,6.74,p.x))*sun;
	vec2 left = p-vec2(3.05,seams.x-.92);
	vec2 right = p-vec2(5.06,seams.y+.92);
	float edge = min(length(left),length(right));
	sea *= 1.-sun*.56*bell(edge*2.);
	sea += vec3(.6,.85,.92)*sun*.42*bell((edge-.49)*16.)*(.6+b.b);
	seam *= 1.+.48*(1.-smoothstep(.24,.59,abs(seams.x-seams.y)));
	sea += vec3(1.,.705,.307)*(.23+spark*1.31+.28*b.b)*ray;
	sea += vec3(1.,.59,.179)*(.69+.66*spark+.28*b.b)*seam;
	sea += vec3(1.,.89,.61)*.55*bell((split+.034*sin(p.x*11.+clock*3.))*32.)*seam;
	sea += vec3(.93,.85,.55)*.54*bell((rim-.985)*47.)*(1.-coast);
	float age = max(.0,clock-port.z);
	float spread = length(p-port.xy);
	float spring = exp(-age*1.66) * bell((spread-1.52*age)*5.);
	sea += vec3(1.,.83,.41)*spring;
	sea = mix(sea,vec3(.26,.46,.62),.29*smoothstep(5.,7.,abs(p.y)));
	float outer = smoothstep(7.,18.,abs(p.y));
	sea = mix(sea,mix(vec3(.079,.246,.345),vec3(.31,.67,.76),foam),outer);
	ALBEDO = sea;
}
