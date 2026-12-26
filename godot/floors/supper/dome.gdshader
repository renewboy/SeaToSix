shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lift;
uniform float clock;
varying vec3 dome;

void vertex() {
	dome = VERTEX / vec3(4.42,3.06,4.42);
}

void fragment() {
	vec3 direction = normalize(dome);
	vec2 p = direction.xz/(1.+.36*direction.y);
	vec2 q = p*vec2(.52,1.48)+vec2(.009*clock,.08*lift);
	float broad = texture(cloud,q).b;
	float fleck = texture(cloud,2.57*q+vec2(.005*clock,.0)).b;
	float mist = smoothstep(.47,.75,.67*broad+.33*fleck+.041*sin(28.*p.y));
	vec3 sky = mix(vec3(.99,.54,.26),vec3(.119,.301,.616),smoothstep(-.48,.63,p.y));
	sky = mix(sky,mix(vec3(.86,.49,.38),vec3(1.,.91,.74),fleck),mist*.88);
	vec2 sun = p-vec2(.074-.232*lift,-.374+.437*lift);
	float r = length(sun);
	sky += vec3(1.,.64,.27)*exp(-4.7*r);
	sky = mix(sky,vec3(1.,.998,.847),1.-smoothstep(.083,.091,r));
	float edge = exp(-15.*direction.y);
	sky += vec3(.8,.49,.15)*(edge+.49*exp(-118.*abs(direction.y-.139)));
	ALBEDO = sky*(.38+.62*lift);
}
