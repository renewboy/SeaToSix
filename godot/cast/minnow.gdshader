shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clock;
uniform int ordinal;
uniform vec2 curiosity;
varying vec3 rest;
varying flat float fin;
varying float shimmer;

mat2 rotate_by(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

float bell(float d) {
	return exp(-d * d);
}

void vertex() {
	vec3 p = VERTEX;
	rest = vec3(-p.x, p.yz);
	float s = rest.x;
	fin = UV2.x;
	float phase = float(ordinal) * 1.9;
	float beat = clock * (8.2 + 0.63 * float(ordinal)) + phase;
	beat += 0.6 * sin(clock * 1.6 + phase);
	float swim = beat - 0.069 * s;
	float k = smoothstep(22.0, 108.0, s);
	vec3 n = NORMAL;
	// The smallest fish has a skewed fork and a shorter bottom lobe.
	if (ordinal == 2) {
		float skew = smoothstep(65.0, 97.0, s);
		p.y += skew * 4.0;
		float interest = 1. - smoothstep(1.,44.,s);
		p.y += curiosity.y*interest*7. + skew*3.5*length(curiosity)*sin(beat*1.31);
		p.z += curiosity.x*interest*4.5;
		n.xy = rotate_by(curiosity.y*interest*.13)*n.xy;
		if (fin == -1.) { p.x += 6.0 * UV.x; }
		p.y *= 1.15;
	}
	if (fin == 5.) {
		p.y += UV.x * 1.55 * sin(beat * .57);
		p.z += UV.x * 1.3 * cos(beat * .57);
	}
	float yaw = .48 * k * cos(swim) - .046 * sin(beat);
	p.z += 9.3 * k * sin(swim);
	p.x += k * 5.2 * (0.92 + .69 * cos(swim));
	p.y += 3.2 * k * sin(swim + 1.2);
	n.xz = rotate_by(yaw) * n.xz;
	mat2 roll = rotate_by(0.19 * sin(beat * .47 + 0.01 * s));
	p.yz = roll * p.yz;
	n.yz = roll * n.yz;
	shimmer = 0.5 + 0.5 * cos(beat * 0.47 + s * .04);
	VERTEX = p;
	NORMAL = n;
}

// Gloss is painted in the fish's own coordinates. Only its reflection rolls
// with the swimmer, so the silver flank stays continuous through a turn.
void fragment() {
	float s = rest.x;
	float y = rest.y;
	vec3 n = normalize(NORMAL);
	if (n.z < 0.) n = -n;
	bool little = ordinal == 2;
	vec3 ink = little ? vec3(.586,.073,.049) : vec3(.027,.139,.263);
	vec3 blue = little ? vec3(.954,.295,.112) : vec3(.058,.387,.624);
	vec3 silver = little ? vec3(1.,.731,.384) : vec3(.556,.818,.882);
	vec3 gleam = little ? vec3(1.,.916,.668) : vec3(.789,.981,.989);
	vec3 cream = vec3(1.,.981,.858);
	vec3 col;
	if (fin == 0.) {
		float face = 1. - smoothstep(10.,24.,s);
		float body = smoothstep(12.,27.,s)*(1.-smoothstep(59.,84.,s));
		float rim = 1.-smoothstep(.06,.62,n.z);
		// The dorsal blue gives way to pale nacre, then cooler reflected
		// light from below. The lateral stripe tapers into the tail stock.
		float side = n.y;
		float line = y-1.45+.00155*(s-36.)*(s-36.);
		float band = line/(1.17+1.12*body);
		col = mix(ink,blue,.19+.81*smoothstep(.26,.87,side));
		col = mix(col,silver,.95*(1.-smoothstep(-.32,.36,side)));
		col = mix(col,blue,.49*smoothstep(.39,.95,-side));
		col = mix(col,gleam,.31*bell((side+.39)*3.9)*body);
		col = mix(col,cream,(.69+.18*shimmer)*bell(band)*smoothstep(13.,26.,s));
		col += gleam*.19*bell((band-.58)*3.)*body;
		float pearl = bell((s-32.-11.*shimmer)*.048);
		col += vec3(.13,.108,.07)*pearl*bell((side+.52)*6.);
		col = mix(col,blue,.56*smoothstep(65.,81.,s));
		float crown = side-.70-.085*shimmer;
		col += gleam*(.27*bell(5.3*crown)+.24*bell(17.*crown))*(.52+.48*body);
		col = mix(col,ink,.68*rim);
		// Curved gill cover and a narrow line of light under the chin.
		float gill = s-18.8+.051*y*y;
		col = mix(col,ink,.53*bell(gill*.74)*bell(y*.119));
		col += gleam*.26*bell((gill+1.9)*.68)*bell(y*.13);
		col += cream*.17*bell((side+.7)*9.)*face;
		float mouth = y-.28+.36*s-.069*s*s;
		col = mix(col,ink,.93*bell(mouth*2.24)*(1.-smoothstep(4.,6.6,s)));
		// A recessed gold iris, dark glass and two soft window highlights.
		vec2 eye = vec2(10.1-s,y-1.5);
		float radius = length(eye);
		float aa = clamp(.62*fwidth(radius),.085,.82);
		vec3 gold = mix(vec3(.85,.51,.19),vec3(1.,.912,.616),smoothstep(1.7,4.1,abs(eye.y-.84)));
		gold += .17*bell((radius-3.82)*4.);
		col = mix(col,ink,.68*(1.-smoothstep(4.03,4.78,radius)));
		col = mix(col,gold,1.-smoothstep(4.04-aa,4.04+aa,radius));
		vec3 glass = vec3(.018,.042,.084)+vec3(.03,.108,.144)*smoothstep(.55,3.,-eye.y);
		glass += vec3(.088,.155,.177)*bell(length(eye-vec2(.55,1.48))*.65);
		glass += vec3(.07,.18,.21)*bell((radius-2.63)*4.)*smoothstep(.7,2.7,-eye.y);
		col = mix(col,glass,1.-smoothstep(3.22-aa,3.22+aa,radius));
		float glint = length(eye-vec2(1.,1.20));
		col = mix(col,cream,.97*(1.-smoothstep(.35,.92+aa,glint)));
		col += gleam*.68*bell(length(eye-vec2(-.48,1.84))*2.95);
	} else {
		// A single curved fold across the web, without a repeating sawtooth.
		float r = UV.x;
		float chord = UV.y;
		float sheen = bell((chord-.34-.15*r)*3.4);
		col = mix(ink,blue,.31+.62*r);
		col = mix(col,gleam,(.09+.22*r)*sheen);
		col += gleam*.15*bell((chord-.086)*17.)*smoothstep(.08,.59,r);
		col = mix(col,ink,.57*smoothstep(.54,1.,chord));
		if (little) col *= vec3(1.055,.81,.74);
	}
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col,vec3(0.)),vec3(2.2));
}
