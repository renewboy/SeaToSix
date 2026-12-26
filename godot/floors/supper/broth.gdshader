shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float clock;
uniform float depth;
uniform float tilt;
uniform float basin;
uniform vec2 focus;
uniform vec2 bow;
uniform float launch;
varying vec3 world;
void vertex() {
	vec2 q = UV;
	float waves = sin(22.*q.y+clock*2.3+q.x*3.) + .43*sin(37.*q.x-2.9*clock+4.*q.y);
	VERTEX.y += (.00035+.0017*depth)*waves*(1.-smoothstep(.72,1.,length(q)));
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 q = UV;
	float x = q.x;
	float y = q.y;
	float t = clock;
	float r = length(q);
	float ripple = sin(x*8.2 + sin(y*6.3+t)*1.4) * cos(y*41.-t*2.7+sin(x*3.+t));
	float chop = sin(x*19.-y*31.+t*1.1)*cos(y*26.-t*2.1+x*4.);
	vec3 gold = vec3(1.,.73,.31);
	vec3 sea = mix(vec3(.089,.212,.371),vec3(.119,.609,.722),.54+.31*sin(y*5.+t*.5)+ripple*.19);
	sea += .114*chop+.046*ripple;
	float sky = smoothstep(.12,.38,-y+.072*ripple);
	sea = mix(sea,vec3(.89,.61,.405)+vec3(.071,.15,.17)*chop,sky);
	vec3 base = mix(vec3(.649,.291,.063),vec3(.281,.494,.564),basin);
	base *= .89+.08*ripple+.079*chop;
	vec3 color = mix(base,sea,depth);
	float horizon = y+.203-.052*sin(3.*x+t*.65);
	float sparkle = smoothstep(.52,.86,.69*ripple+.64*chop);
	color += vec3(.57,.38,.16)*sparkle*(.29+.37*depth);
	float flare = length((q-focus)*vec2(1.,.78));
	float glitter = exp(-5.7*abs(x-focus.x+.044*chop));
	float glow = (1.-smoothstep(.131,.158,flare)) + .73*exp(-flare*5.4);
	glow += sparkle*glitter*.97 + exp(-abs(horizon)*46.)*(.13+depth*.38);
	color += gold*glow*tilt;
	float distance_boat = length((q-bow)*vec2(.68,1.0));
	color *= 1.-launch*.52*exp(-14.*distance_boat);
	color += vec3(.91,.97,.91)*launch*smoothstep(.53,1.,cos(distance_boat*34.-t*6.))*exp(-4.2*distance_boat);
	color *= 1.-.62*smoothstep(.83,.99,r);
	color += gold*exp(-abs(r-.978)*180.)*.51;
	ALBEDO = color;
}
