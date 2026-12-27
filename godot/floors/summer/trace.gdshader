shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform float reach;
uniform float brightness;
uniform float clock;
uniform float crest;
uniform float returning;
varying float flicker;
void vertex() {
	float u=UV.x*reach;
	float wave = sin(27.*u-5.*clock*(1.-2.*returning));
	float v=UV.y-.5;
	float bend=.051*sin(7.*u+clock*.85);
	VERTEX=vec3(.21+u*1.31,1.394+.086*v+(.016+.037*crest)*wave+bend,.72);
	flicker=.62+.37*cos(11.*u-3.*clock);
}
void fragment() {
	float halo=UV.y-.50;
	float width=exp(-abs(halo)*5.0);
	float trim=exp(-abs(halo)*32.);
	float edge=smoothstep(0.,.12,UV.x)*(1.-smoothstep(.78,1.,UV.x));
	ALBEDO=mix(vec3(.31,.61,.73),vec3(.98,.75,.30),.62+.38*flicker);
	ALPHA=brightness*edge*(width*.62+.42*trim);
}
