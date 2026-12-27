shader_type spatial;
render_mode unshaded, cull_disabled;

// Original mesh coordinates are in thousandths of body length, with +Y up.
// UV2.x identifies trunk (0), pectorals (±1), flukes (±2) and dorsal (3).
uniform sampler2D pigment : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float rise;
uniform float blink;
uniform float spine_arc;
uniform float opal = 0.;
// Orthographic cloth stage. The other cameras use the rest-space mesh.
uniform bool threaded = false;
uniform vec4 backbone[33];
uniform float pixel_scale = 1.;
varying vec3 rest;
varying vec3 deformed;
varying flat float part;

mat2 turn(float a) {
	float c = cos(a), s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

float wash(float x) {
	return exp(-x * x);
}

void vertex() {
	part = UV2.x;
	rest = vec3(-VERTEX.x, VERTEX.yz);
	float s = rest.x;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	float respiration = sin(clock * 0.94 - 0.002 * s) + 0.15 * sin(clock * 1.88);
	float beat = clock * 1.38 + 0.16 * sin(clock * 0.83);

	// The shoulder is tucked underneath the trunk. The distal wrist follows it.
	if (abs(part) == 1.0) {
		float r = UV.x;
		s = 305.0;
		float swing = 0.045 * sin(beat - 0.66 * r - part * 0.35)
		            + 0.013 * sin(beat * 0.42) + 0.009 * rise;
		mat2 sweep = turn(swing);
		vec2 pivot = vec2(-305.0, -57.0);
		p.xy = pivot + sweep * (p.xy - pivot);
		// Adduction during ascent keeps the long flipper tucked along the flank.
		p.y += (35.0 - 29.0 * rise) * r;
		n.xy = sweep * n.xy;
		mat2 twist = turn(part * (0.105 * sin(beat - r * 1.5) + 0.033 * rise) * r);
		vec2 wrist = vec2(-68.0, 92.0 * part);
		p.yz = wrist + twist * (p.yz - wrist);
		n.yz = twist * n.yz;
	}
	float chest = smoothstep(0.0, 175.0, s) * (1.0 - smoothstep(380.0, 590.0, s));
	p.y += respiration * chest * (3.0 + 0.032 * (p.y + 45.0));
	p.z *= 1.0 + chest * 0.042 * respiration;

	// Axial twisting brings the two horizontal fluke blades into silhouette.
	float roll = smoothstep(613.0, 795.0, s);
	if (abs(part) == 2.0) {
		s = min(s, 838.0);
		float fan = sin(beat - UV.x * 1.25);
		p.y += 9.0 * fan * UV.x * UV.x;
		n.yz = turn(-0.16 * fan * UV.x * part) * n.yz;
	}
	mat2 twist = turn(-roll * (0.708 + 0.066 * sin(beat - 1.12) - 0.062 * sin(beat)));
	p.yz = twist * p.yz;
	n.yz = twist * n.yz;

	// Wave propagates through the lumbar vertebrae into the tail stock.
	float u = clamp((s - 340.0) / 498.0, 0.0, 1.0);
	float arg = beat + 3.58 * (1.0 - u);
	float lift = 23.0 * u * u * sin(arg) - 12.0 * smoothstep(463.0, 827.0, s);
	float slope = (23.0 / 498.0) * u * (2.0 * sin(arg) - 3.58 * u * cos(arg));
	if (abs(part) == 2.0) {
		// Fluke pitch lags behind the peduncle on the return stroke.
		slope = mix(slope, slope * .31 + .069 * cos(beat), smoothstep(816.0, 917.0, rest.x));
	}
	mat2 bend = turn(-atan(slope));
	vec2 axis = vec2(-min(s, 838.0), -40.0 * (1.0 - smoothstep(620.0, 845.0, s)));
	p.xy = axis + bend * (p.xy - axis);
	n.xy = bend * n.xy;
	p.y += lift - p.x * rise * 0.13;
	n.xy = turn(rise * 0.13) * n.xy;
	// Carry the flukes behind the shoulders as the spine rolls into an arc.
	float position_along = clamp(-p.x*.001,0.,1.);
	float bend_angle = PI*position_along;
	p.y += spine_arc*82.0*sin(bend_angle);
	n.xy = turn(spine_arc*.258*cos(bend_angle))*n.xy;
	deformed = p;
	if (threaded) {
		float f = clamp(position_along*32.,0.,32.);
		int i = min(int(f),31);
		vec4 line = mix(backbone[i], backbone[i+1], f-float(i));
		vec2 heading = normalize(line.zw);
		vec2 up = vec2(-heading.y, heading.x);
		p.xy = line.xy + up*p.y*pixel_scale;
		p.z *= pixel_scale;
		p *= .01;
		n.xy = n.x*heading+n.y*up;
	}
	VERTEX = p;
	NORMAL = n;
}

// The corners of the eyelids stay fixed during a blink.
vec3 eye(vec3 color, vec2 p) {
	p.y -= p.x * 0.065;
	float xx = p.x * p.x;
	float orbit = length(p / vec2(24.0, 14.0));
	float arch = p.y + 0.018 * xx + .55 * sin(.22 * p.x);
	color *= 1.0 - 0.28 * wash((orbit - 0.83) * 4.2);
	color += vec3(0.20, 0.27, 0.31) * wash((arch - 13.5) * 0.35) * wash(p.x * 0.055);
	color += vec3(0.09, 0.16, 0.22) * wash((arch - 18.0) * 0.97) * wash(p.x * 0.052);
	float lower = -5.4 + 0.029 * xx;
	float upper = mix(6.1 - 0.031 * xx, lower - 1.1, blink);
	float line = min(p.y - lower, upper - p.y);
	float rim = wash(max(0.0, abs(p.x) - 10.0) * 0.18);
	color += vec3(0.12, 0.20, 0.22) * wash((p.y - lower + 3.3) * 0.69) * rim;
	color = mix(color, vec3(0.022, 0.058, 0.107), smoothstep(-2.35, -0.45, line) * rim);
	color = mix(color, vec3(0.027, 0.072, 0.135), wash((p.y - upper) * 0.67) * rim * 0.95);
	vec2 v = p - vec2(1.0 + 1.3 * sin(clock * 0.76), 0.68 * sin(clock * 0.51));
	float rad = length(v);
	vec3 iris = mix(vec3(0.10, 0.18, 0.24), vec3(0.48, 0.33, 0.19), 1. - smoothstep(6.0, 7.5, rad));
	iris = mix(iris, vec3(0.009, 0.024, 0.061), 1.0 - smoothstep(4.3, 5.1, rad));
	iris *= 1.0 - smoothstep(0.0, 4.0, v.y) * 0.69;
	iris += vec3(0.14, 0.25, 0.31) * wash((v.y - 2.2) * .62);
	iris += vec3(1., .99, .86) * wash(length((v - vec2(2.5, 2.25)) / vec2(1.75, 1.25)));
	iris += vec3(.73, .92, 1.) * wash(length(v + vec2(2.2, 1.6)) * 1.04);
	return mix(color, iris, smoothstep(-0.45, 0.65, line));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (n.z < 0.0) { n = -n; }
	float s = rest.x;
	float y = rest.y;
	vec2 pos = vec2(-s, y);
	if (abs(part) == 2.0) {
		pos.y += rest.z * .69;
	}
	vec2 brush_uv = pos * mat2(vec2(0.97, -0.24), vec2(0.24, 0.97));
	vec4 pat = texture(pigment, brush_uv / vec2(385., 302.));
	vec4 fine = texture(pigment, (brush_uv + vec2(51., 7.)) / vec2(176., 187.));
	float field = pat.x - 0.5;
	float dry = pat.y - 0.5;
	float grain = fine.x + fine.y - 1.;
	float texture_bias = field * 0.11 + dry * 0.06 + grain * 0.035;
	float key = dot(normalize(vec3(0.46, 0.84, -0.16)), n);
	float steep = 1.0 - clamp(n.z, 0., 1.);
	float lit = smoothstep(-0.12, 1.04, key + texture_bias * 1.56);
	float glint = pow(steep, 2.3) * smoothstep(0., .72, key);
	vec3 ink = mix(vec3(.060, .175, .303), vec3(.071, .325, .454), smoothstep(156., 870., s));
	vec3 sky = mix(vec3(.247, .48, .654), vec3(.3, .626, .705), smoothstep(310., 774., s));
	vec3 foam = vec3(.783, .847, .844);
	vec3 col = mix(ink, sky, lit);
	float flecks = 0.224;
	float back = 0.;
	float lit_water = 1.0;
	if (part == 0.0) {
		float a = abs(UV.y);
		float jaw = UV2.y;
		float head = 1. - smoothstep(170., 238., s);
		back = 1.0 - smoothstep(0.73, 1.67, a);
		// The dark lip disappears into the pale pleats at the corner of the mouth.
		float throat = mix((a - 1.932) * 81.0, -jaw - 9., head);
		float boundary = throat + 16.0 * field + 4.0 * dry + 2.2 * grain;
		float bib = smoothstep(-9., 14., boundary) * (1. - smoothstep(392., 587., s));
		vec3 belly = mix(vec3(.342, .517, .617), foam, clamp(0.34 + head * .24 + n.y * -.27 + texture_bias * 2., 0., 1.));
		col = mix(col, belly, bib * .91);
		float pleat = (a - 1.36) * 9.2 + 0.63 * wash((s - 87.) / 94.)
			+ 0.26 * sin(3. * a + .02 * s) + .32 * field + .104 * dry;
		float valley = 0.5 + 0.5 * cos(TAU * pleat);
		float groove = 1.0 - smoothstep(0.30, .78, fwidth(pleat));
		float span = smoothstep(8., 40., s) * (1. - smoothstep(320., 514., s));
		col *= 1.0 - groove * span * bib * (.235 + field * .25 + dry * .11) * valley * valley * valley;
		col += vec3(.079, .076, .07) * sin(TAU * pleat) * bib * groove * span;
		col = mix(col, vec3(.025, .072, .135), wash(jaw * .57) * head * .87);
		col += vec3(.175,.24,.23) * wash((jaw + 3.75 + dry * 2.0) * .57) * head;
		col += vec3(.09, .12, .135) * wash((jaw - 3.6) * .7) * head;
		// A muted cast shadow gives the near shoulder depth.
		vec2 shoulder = vec2(s - 321., y + 63. + (s - 321.) * .52);
		col *= 1. - .21 * wash(length((shoulder + vec2(-32., 23.)) / vec2(63., 19.)));
		float rim = length(shoulder / vec2(39., 26.));
		col += vec3(.074, .094, .122) * wash((rim - 1.13 + .12 * dry) * 6.) * (1.0 - smoothstep(303., 343., s));
		// Cheek folds curve away below the eye.
		float crease = y + 65.0 + .156 * (s - 211.) - .003 * (s - 225.) * (s - 225.);
		float fade = wash((s - 232.) * .022);
		col += vec3(.08, .145, .16) * wash((crease + 2.1 * dry) * .33) * fade;
		col += vec3(.072, .123, .161) * wash((crease + 6.0 + 1.8 * dry) * .61) * fade;
		col *= 1.0 - .19 * wash((crease - 4.6) * .35) * fade;
		col += vec3(.173, .218, .231) * UV.x;
		flecks += .17 * head + .31 * UV.x;
		lit_water = mix(.095, 1., smoothstep(185., 385., s));
	} else if (abs(part) == 1.0) {
		float r = UV.x, edge = UV.y;
		float white = smoothstep(.42, .76, edge + field * .52 + dry * .22 + UV2.y * .025);
		col = mix(col, vec3(.464, .647, .766), .22 + r * .4 + lit * .205);
		col = mix(col, vec3(.87, .922, .88), white * (.49 + .39 * r));
		col += .10 * wash((edge - .45 + dry * .095) * 7.);
		col = mix(vec3(.071, .21, .337), col, smoothstep(.055, .295, r));
		glint *= smoothstep(.18, .46, r);
		if (part < 0.) { col *= vec3(.41, .51, .56); }
		flecks = .25 + .15 * r;
		lit_water = .14;
	} else if (abs(part) == 2.0) {
		float edge = UV.y;
		col += .065 * wash((edge - .24 + field * .1) * 7.0);
		float lip = smoothstep(.88, 1.075, edge + field * .28 + .09 * dry) * smoothstep(.22, .45, UV.x);
		col = mix(col, vec3(.646,.775,.823), lip * .77);
		flecks = .312;
		back = part > 0. ? .6 : .18;
	} else {
		col = mix(ink, sky, .66 + .18 * lit + .17 * UV.x);
		col = mix(col, vec3(.49, .72, .777), (1.0 - smoothstep(8., 26., y)) * .53);
		back = .93;
	}
	float inkstroke = texture(pigment, brush_uv * vec2(.00105, .008)).y - .5;
	col += texture_bias + .067 * grain * lit + inkstroke * .081;
	col += vec3(.67, .72, .752) * flecks * (pat.b + .54 * fine.b);
	col += vec3(.638, .57, .43) * glint;
	vec2 q = deformed.xy + vec2(12., 5.) * clock;
	q = mat2(vec2(.94, -.34), vec2(.34, .94)) * q;
	q.y += 24.0 * sin(clock * .43 + .008 * q.x) + 0.21 * deformed.z;
	q += vec2(pat.r - .5, fine.r - .5) * 1.93;
	float caustic = texture(pigment, q / vec2(837.0, 435.0)).a;
	float light = caustic * caustic * (.558 + field * .35 + dry * .18) * lit_water * (.22 + .95 * back);
	col += vec3(.912, .885, .603) * light + vec3(.052, .11, .09) * caustic;
	if (part == 0. && abs(s - 214.) < 54. && abs(y + 46.) < 42.) {
		col = eye(col, vec2(214. - s, y + 46.));
	}
	col = mix(col,col*vec3(.78,1.17,1.08)+vec3(.12,.086,.083),opal);
	ALBEDO = max(vec3(.0), OUTPUT_IS_SRGB ? col : pow(max(col,vec3(.0)), vec3(2.2)));
}
