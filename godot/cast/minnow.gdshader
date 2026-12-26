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

void fragment() {
	float s = rest.x;
	float y = rest.y;
	vec3 n = normalize(NORMAL);
	if (n.z < 0.0) { n = -n; }
	bool little = ordinal == 2;
	vec3 ink = little ? vec3(.63, .074, .041) : vec3(.017,.124,.238);
	vec3 blue = little ? vec3(.967,.279,.09) : vec3(.033,.352,.579);
	vec3 silver = little ? vec3(1.,.753,.335) : vec3(.555,.817,.881);
	vec3 cream = vec3(1.,.991,.855);
	vec3 col;
	if (fin == 0.) {
		float belly = 1. - smoothstep(-.57, .37, n.y);
		float scales = sin(y * 2.03) * sin(.92 * s + .81 * cos(y * .98));
		col = mix(ink, blue, smoothstep(.29, .64, n.y));
		col = mix(col, silver, .84 * belly);
		col = mix(col, ink, .54 * smoothstep(.42, .95, -n.y));
		col += scales * .079 * smoothstep(13., 26., s);
		float stripe = y - 1.6 + .0019 * (s - 37.) * (s - 37.);
		col = mix(col, cream, (.66 + .34 * shimmer) * bell(stripe * .45) * smoothstep(9., 23., s));
		col += cream * .46 * bell((n.y - .78) * 6.0);
		float gill = s - 18.5 + .061 * y * y;
		col = mix(col, ink, .68 * bell(gill * .84) * bell(y * .12));
		col += cream * .37 * bell((gill + 2.2) * .85) * bell(y * .14);
		col = mix(col, ink, .77 * (1. - smoothstep(.05, .53, n.z)));
		col *= 1.0 - .73 * bell((y + 1.55 - .3 * s) * .91) * (1. - smoothstep(3., 9., s));
		vec2 eye = vec2(10.1 - s, y - 1.5);
		col = mix(col, vec3(1., .863, .527), 1. - smoothstep(3.74, 4.6, length(eye)));
		col = mix(col, vec3(.012,.047,.08), 1. - smoothstep(2.94, 3.38, length(eye)));
		col += cream * bell(length(eye - vec2(1., 1.1)) * .81);
	} else {
		float r = UV.x;
		float rays = fract(UV.y * 4.3);
		col = mix(ink, blue, .44 + .43 * r);
		col += .21 * (1. - rays) * smoothstep(.1, .4, r);
		if (little) { col *= vec3(1.18, .67, .65); }
		col = mix(col, ink, .76 * smoothstep(.73, .99, UV.y));
	}
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)),vec3(2.2));
}
