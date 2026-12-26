shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float age;
uniform float gain;
uniform float seed_phase;
uniform bool inward;
uniform bool lamp;
uniform bool plankton;
uniform bool ember;
uniform bool glint;
uniform vec3 hue = vec3(.609,.889,1.);

void fragment() {
	vec2 p = UV-.5;
	float r = length(p);
	float a = atan(p.y,p.x);
	vec3 col = hue;
	float strength = 0.;
	if (ember) {
		col = mix(vec3(1.,.246,.042),vec3(1.,.956,.573),exp(-r*14.));
		strength = (.5*exp(-r*10.)+1.4*exp(-r*r*812.)+.26*exp(-r*r*66.));
	} else if (glint) {
		strength = .38*exp(-r*r*29.)+.9*exp(-r*r*391.);
	} else if (plankton) {
		vec2 plane = p*vec2(1.,1.18);
		for (int i=0;i<3;i++) {
			float size = 74.+float(i)*28.;
			vec2 uv = plane*size + vec2(-.39*age,.18*age)*float(i+1);
			vec2 cell = floor(uv);
			vec2 seed = fract(sin(vec2(dot(cell,vec2(12.91,78.9)),dot(cell,vec2(66.21,31.29))))*15821.244);
			float fade = smoothstep(.938,.997,seed.x);
			vec2 v = fract(uv)-.25-.5*seed;
			strength += fade*(exp(-dot(v,v)*192.)+.138*exp(-dot(v,v)*28.))*(.46+.38*cos(seed.y*52.+1.82*age));
		}
	} else if (lamp) {
		col = vec3(1.,.681,.242);
		strength = (.57*exp(-r*7.)+.65*exp(-r*26.)+1.8*exp(-r*r*3520.))*(.97+.043*sin(age*5.));
	} else {
		float u = .044+.95*(1.-pow(1.-clamp(age/1.44,0.,1.),2.));
		float d = r-.45*(inward ? (1.-u) : u);
		d += .003*sin(5.*a+age*2.)+.002*cos(13.*a+seed_phase);
		float wc = max(.00164, fwidth(r));
		float line = exp(-abs(d)/wc)+.46*exp(-abs(d-.026)/wc)+.32*exp(-abs(d+.05)/wc);
		float spots = pow(max(0.,cos(54.*a+seed_phase)),6.);
		strength = (line*(.32+.68*spots) + .29*exp(-abs(d)*29.) + .12*exp(-r*12.))
			* (1.-smoothstep(.31,1.29,age));
	}
	ALBEDO = col;
	ALPHA = clamp(strength*gain,.0,1.);
}
