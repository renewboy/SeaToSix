shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

uniform sampler2D mural : source_color, filter_linear, repeat_disable;

float stroke(float d, float r) {
	return 1.0 - smoothstep(r - 0.75, r + 0.75, abs(d));
}

// The same sun, boat, fish and pencil marks the player finds under the paper.
vec3 drawing(vec2 p) {
	vec2 uv;
	float strength = 1.0;
	if (p.x > 1220.0) {
		uv = (p - vec2(1320, 400)) / 0.94 + vec2(1040, 510);
		strength = smoothstep(924.0, 942.0, uv.x);
	} else if (p.y > 433.0) {
		uv = (p - vec2(55, 457)) / vec2(1.26, 0.926) + vec2(0, 430);
		uv.y += 71.0 * (1.0 - smoothstep(250.0, 383.0, uv.x)) * smoothstep(451.0, 530.0, p.y);
		strength = smoothstep(0.0, 60.0, uv.x) * (1.0 - smoothstep(840.0, 905.0, uv.x));
		strength *= smoothstep(mix(454.0, 406.0, smoothstep(418.0, 460.0, uv.x)), 470.0, uv.y);
		strength *= 1.0 - smoothstep(701.0, 733.0, uv.y) * smoothstep(430.0, 520.0, uv.x);
	} else if (p.x < 505.0) {
		uv = (p - vec2(338, 170)) / 0.65 + vec2(310, 266);
		strength = 1.0 - smoothstep(448.0, 461.0, uv.y);
		strength *= smoothstep(3.0, 118.0, uv.x) * (1.0 - smoothstep(495.0, 553.0, uv.x));
		strength *= 1.0 - smoothstep(492.0, 502.0, uv.x) * (1.0 - smoothstep(350.0, 390.0, uv.y));
	} else {
		uv = (p - vec2(1065, 158)) / 0.96 + vec2(741, 192);
		strength = smoothstep(494.0, 506.0, uv.x) * (1.0 - smoothstep(349.0, 370.0, uv.y));
	}
	strength *= smoothstep(0.0, 26.0, uv.y);
	vec3 dye = texture(mural, uv / 1200.0).rgb;
	return mix(vec3(1), dye / vec3(0.9451, 0.8667, 0.6824), strength);
}

vec3 chalk(vec3 wall, vec2 p, float grit) {
	bool number = p.y < 299.0;
	float pitch = number ? 70.0 : 113.0;
	float n = floor((p.x - 710.0) / pitch);
	float i = n + (number ? 1.0 : 4.0);
	float em = number ? 53.0 : 102.0;
	vec2 q = p - vec2(710.0 + (n + 0.5) * pitch, number ? 237.0 : 365.0);
	if (i < 0.0 || i >= (number ? 2.0 : 8.0) || abs(q.y) > em * 0.57) return wall;
	q.y += sin(24.71 * i) * 1.4;
	q += (vec2(grain(p * 0.39), grit) - 0.5) * 1.14;
	float t = time_s - (number ? 0.23 + 0.06 * i : 0.428 + 0.060 * i);
	float reveal = smoothstep(0.0, 0.175, t - (0.052 * q.x + 0.097 * q.y) / em - 0.036 * grit);
	int index = int(i) + (number ? 0 : 2);
	float core = glyph(q, index, em);
	float grit_edge = glyph(q + vec2(grit - 0.5, grain(p * 0.33) - 0.5) * 7.0, index, em);
	float pigment = mix(core, grit_edge, 0.15 + 0.13 * grit);
	pigment *= 0.91 + 0.15 * grit - 0.41 * smoothstep(0.93, 1.0, grit);
	vec3 color = (number || i >= 5.0) ? vec3(0.675, 0.223, 0.115) : vec3(0.067, 0.245, 0.29);
	return mix(wall, color, pigment * reveal);
}

// The blue-green paper has the trailing vines and five-petal print of the room.
float blade(vec2 p, vec2 v, float blur) {
	vec2 q = vec2(dot(v, p), dot(vec2(-v.y, v.x), p)) / dot(v, v);
	return 1.0 - smoothstep(1.0 - blur, 1.0 + blur, abs(q.x) + 5.5 * q.y * q.y);
}

vec3 wallpaper(vec2 p, float weather) {
	vec2 q = p / vec2(155, 167);
	q.y += 0.5 * mod(floor(q.x), 2.0);
	float dir = sign(0.5 - mod(floor(q.x), 2.0));
	q = fract(q) - 0.5;
	q += (weather - 0.45) * 0.036;
	q.x *= dir;
	float stem = stroke((q.x - 0.049 * sin(8.0 * q.y)) * 155.0, 1.45) * (1.0 - smoothstep(0.23, 0.42, q.y));
	float leaves = blade(q - vec2(0.158, 0.16), vec2(0.13, -0.087), 0.11);
	leaves += blade(q - vec2(-0.092, 0.054), vec2(-0.132, -0.11), 0.11);
	leaves += blade(q - vec2(0.094, -0.082), vec2(0.147, -0.082), 0.11);
	vec2 bloom = q + vec2(0.045, 0.249);
	float petals = 1.0 - smoothstep(0.102, 0.119, length(bloom) - 0.031 * cos(5.0 * atan(bloom.y, bloom.x + 0.00001)));
	float trim = stroke((abs(q.x) - 0.34 + 0.097 * cos(q.y * TAU)) * 155.0, 0.95);
	trim += stroke(length(vec2(abs(q.x) - 0.26, q.y)) * 155.0, 3.2);
	vec3 paint = mix(vec3(0.295, 0.546, 0.543), vec3(0.126, 0.32, 0.321), 0.82 * min(1.0, stem + leaves));
	paint = mix(paint, vec3(0.935, 0.831, 0.595), max(0.46 * trim, 0.86 * petals));
	return mix(paint, vec3(0.836, 0.425, 0.192), stroke(length(bloom) * 155.0, 4.15));
}

float window_light(vec2 p, float t) {
	vec2 w = vec2(p.x + p.y * 0.59, p.y + p.x * 0.194);
	w.x += 15.0 * cos(t * 1.38);
	float sun = smoothstep(416.0, 463.0, w.x) * (1.0 - smoothstep(1680.0, 1724.0, w.x));
	sun *= smoothstep(178.0, 207.0, w.y) * (1.0 - smoothstep(881.0, 922.0, w.y));
	sun *= 0.33 + 0.67 * smoothstep(11.0, 38.0, abs(w.x - 1419.0));
	sun *= 0.31 + 0.69 * smoothstep(8.0, 33.0, abs(w.y - 311.0));
	if (p.x < 630.0 || p.y < 250.0) {
		vec2 q = vec2(470.0 - p.x + 0.43 * p.y, p.y + 0.3 * p.x);
		q.x += 19.0 * sin(1.78 * air_s + q.y * 0.008);
		float twig = 1.0 - smoothstep(0.0, 14.0, abs(q.x + 66.0 * sin(q.y * 0.011)));
		for (int j = 0; j < 6; j++) {
			float k = float(j);
			float y = k * 56.0 + 97.0;
			vec2 branch = vec2(-66.0 * sin(y * 0.011), y);
			vec2 stem = turn(vec2(81.0, 23.0), 0.49 * sin(k * 5.1 + t * 1.7));
			stem.x *= mod(k, 2.0) * 2.0 - 1.0;
			twig = max(twig, blade(q - branch - stem, stem, 0.6));
		}
		sun *= 1.0 - 0.74 * twig * (1.0 - smoothstep(417.0, 467.0, q.y));
	}
	return sun;
}

// A rolled strip lifts clear of the plaster. Project a spiral on the cut
// end and use the angle on the roll to keep the paper fibres attached.
vec3 peel(vec3 wall, vec2 p, float sun, float t) {
	float pull = smoothstep(0.13, 0.94, t);
	float drift = smoothstep(-0.35, 0.19, t) * 23.0 + smoothstep(0.94, 2.45, t) * 23.0;
	float y = 116.0 + 638.0 * pull + drift + 12.0 * sin(p.x * 0.0045 + pull * 2.2) + 0.043 * (p.x - 740.0);
	y += 4.0 * sin(13.0 * t - 8.0) * smoothstep(0.4, 0.8, t) * (1.0 - smoothstep(0.8, 1.55, t));
	float r = 41.0 + 21.0 * pull + 4.0 * sin(p.x * 0.007);
	float h = p.y - y;
	float end_x = p.x - 1357.0;
	if (h < -r - 126.0 || end_x > 41.0) return wall;
	float under = max(-h - r - 2.0, end_x - 8.0);
	wall *= 1.0 - 0.41 * exp(-max(under, 0.0) * 0.036) * (1.0 - smoothstep(24.0, 40.0, end_x));
	if (h > 0.0 && end_x < 21.0) {
		float wear = texture(surface, p / 588.0).g;
		wall = wallpaper(p, wear) * (0.95 + (wear - 0.44) * 0.63);
		wall *= (1.0 - 0.46 * exp(-max(h - r, 0.0) / 32.0)) * mix(vec3(0.62, 0.69, 0.78), vec3(1.08, 1.0, 0.80), sun);
		wall = mix(wall, vec3(0.78, 0.70, 0.48), 0.8 * (stroke(end_x, 2.3) + stroke(end_x - 8.0, 0.95)));
	}
	float z = h / r;
	vec2 ellipse = vec2(end_x / 21.0, z);
	float outline = length(vec2(max(0.0, ellipse.x), z));
	if (outline > 1.035) return wall;
	float arc = asin(clamp(z, -1.0, 1.0));
	vec2 uv = vec2(p.x, r * arc - 2.0 * y);
	float fibre = texture(surface, uv / 492.0).g;
	vec3 curl = vec3(1.0, 0.864, 0.619) + (fibre - 0.443) * 0.52;
	curl = mix(curl, wallpaper(uv, fibre), 0.108);
	float light = max(0.0, cos(arc + 0.83));
	curl *= mix(vec3(0.53, 0.38, 0.31), vec3(1.14, 1.115, 1.06), light);
	curl *= mix(vec3(0.63, 0.71, 0.86), vec3(1.0, 0.99, 0.92), sun);
	float edge = length(ellipse);
	if (edge < 1.02) {
		float spiral = 6.42 * edge - atan(z, ellipse.x + 0.00001) / TAU + y / (r * PI);
		float winding = 1.0 - smoothstep(0.042, 0.283, abs(fract(spiral) - 0.5));
		vec3 cut = mix(vec3(0.22, 0.133, 0.109), vec3(0.821, 0.587, 0.352), edge);
		cut += vec3(0.32, 0.29, 0.23) * winding;
		curl = mix(curl, cut, 1.0 - smoothstep(0.94, 1.015, edge));
	}
	return mix(wall, curl, 1.0 - smoothstep(0.99, 1.012, outline));
}

vec3 jamb(vec2 p) {
	float x = p.x - 1433.0;
	if (x > 112.0) {
		float y = p.y + x * 0.009;
		float depth = max(0.0, y - 433.0);
		vec3 sky = mix(vec3(0.52, 0.83, 0.888), vec3(1.0, 0.947, 0.756), smoothstep(0.0, 425.0, y));
		float island = 411.0 + 16.0 * sin(x * 0.0173) - 26.0 * grain(vec2(x / 122.0, 17.0));
		sky = mix(sky, vec3(0.547, 0.705, 0.714), smoothstep(island - 5.0, island + 5.0, y));
		vec2 uv = vec2(x / 52.0, 34.0 * log(1.0 + depth * 0.021));
		float glitter = grain(uv + air_s * vec2(-0.36, 0.17));
		float crest = grain(uv * 1.81 + air_s * vec2(0.28, -0.71));
		float path = 1.0 - smoothstep(35.0, 248.0, abs(x - 208.0 + 0.072 * depth));
		vec3 sea = mix(vec3(0.407, 0.713, 0.747), vec3(0.154, 0.485, 0.586), smoothstep(0.0, 499.0, depth));
		sea += 0.16 * glitter + 0.043 * crest;
		sea = mix(sea, vec3(1.0, 0.846, 0.565), path * smoothstep(0.30, 0.88, glitter + 0.19 * crest));
		sea += vec3(0.466, 0.42, 0.306) * smoothstep(0.71, 0.94, crest * path);
		return mix(sky, sea, smoothstep(431.0, 438.0, y));
	}
	vec2 wood = vec2(x + 3.0 * sin(0.012 * p.y), p.y);
	float patina = grain(wood / vec2(2.45, 109.0)) * 0.092 + grain(wood / vec2(6.25, 48.0)) * 0.107;
	vec3 timber = mix(vec3(0.482, 0.213, 0.12), vec3(0.191, 0.424, 0.431), smoothstep(35.0, 36.0, x));
	float bead = abs(x - 91.0);
	timber += patina - 0.115;
	timber *= 0.63 + 0.48 * smoothstep(0.0, 12.0, x) + 0.15 * smoothstep(43.0, 80.0, x);
	timber *= 1.0 - 0.61 * (stroke(x - 34.0, 2.5) + stroke(bead - 10.0, 2.5));
	timber += vec3(0.331, 0.237, 0.155) * (stroke(x - 28.0, 3.4) + stroke(x - 43.0, 2.4) + stroke(bead - 15.0, 1.9));
	timber += vec3(0.64, 0.462, 0.227) * smoothstep(103.0, 112.0, x);
	// Knuckles and screw heads catch the sun on the casement.
	vec2 hinge = vec2(x - 63.0, p.y - 451.0);
	hinge.y = abs(hinge.y) - 301.0;
	float brass = max(abs(hinge.x) - 12.0, abs(hinge.y) - 49.0);
	if (brass < 12.0) {
		timber *= 0.62 + 0.38 * smoothstep(2.0, 12.0, brass);
		float edge = abs(hinge.y) - 34.0;
		float bolt = length(vec2(hinge.x, edge));
		vec3 gold = mix(vec3(0.549, 0.297, 0.138), vec3(0.972, 0.732, 0.416), 0.5 + 0.5 * sin(0.238 * hinge.x));
		gold *= 0.94 - 0.46 * stroke(abs(hinge.y) - 17.0, 1.45) - 0.59 * stroke(bolt - 5.0, 1.2);
		gold *= 1.0 - 0.69 * stroke(edge - hinge.x * 0.65, 0.82) * stroke(bolt, 3.1);
		timber = mix(timber, gold * (0.97 + patina), 1.0 - smoothstep(-1.0, 0.6, brass));
	}
	return timber;
}

vec3 pencil(vec3 back, vec2 p, vec2 tip, float tilt, vec3 lead) {
	vec2 q = turn(p - tip, -tilt);
	float width = min(15.3, 1.6 + q.y * 0.266);
	float outline = max(abs(q.x) - width, -q.y);
	if (outline > 1.5) return back;
	float face = q.x / max(1.0, width);
	float bevel = smoothstep(-0.58, -0.49, face) + 0.46 * smoothstep(0.45, 0.55, face);
	vec3 paint = lead;
	float boundary = 59.0 + 5.0 * cos(q.x * 0.44) + grain(q * 0.3) * 1.28;
	if (q.y < boundary && q.y > 14.0) {
		paint = vec3(0.934, 0.733, 0.517) + 0.126 * (grain(q / vec2(2.88, 31.0)) - 0.5);
	}
	paint *= 0.41 + 0.377 * bevel;
	paint += vec3(0.44, 0.282, 0.133) * (0.34 * stroke(q.x - 7.2, 0.68) + 0.64 * stroke(q.x - width + 1.0, 1.27));
	paint += (grain(q / vec2(1.3, 61.0)) - 0.5) * 0.037;
	return mix(back, paint, 1.0 - smoothstep(-0.86, 1.3, outline));
}

// Only the lip of the enamel tin and a few sharpened pencils are in frame.
vec3 desk(vec3 back, vec2 p) {
	if (p.x > 219.0 || p.x < -188.0 || p.y < 429.0) return back;
	vec2 q = p - vec2(37, 802);
	float u = q.x / 113.0;
	float height = 24.5 * sqrt(max(0.0, 1.0 - u * u));
	float top = length(vec2(q.x, 4.61 * q.y)) - 113.0;
	back = mix(back, vec3(0.082, 0.141, 0.181), 1.0 - smoothstep(-2.0, 1.0, top));
	back += stroke(top, 2.94) * vec3(0.56, 0.42, 0.27);
	if (q.y < 31.0) {
		back = pencil(back, p, vec2(-98, 553), -0.29, vec3(0.14, 0.474, 0.401));
		back = pencil(back, p, vec2(103, 457), 0.162, vec3(0.859, 0.254, 0.132));
		back = pencil(back, p, vec2(-24, 505), -0.191, vec3(0.951, 0.677, 0.241));
		back = pencil(back, p, vec2(193, 564), 0.347, vec3(0.158, 0.376, 0.544));
		back = pencil(back, p, vec2(12, 626), 0.244, vec3(0.555, 0.282, 0.199));
		back = pencil(back, p, vec2(133, 640), 0.219, vec3(0.243, 0.541, 0.517));
	}
	float lip = q.y - height;
	float glint = exp(-abs(u - 0.682) * 9.3);
	vec3 enamel = vec3(0.106, 0.328, 0.372) * (0.86 + 0.38 * u - 0.32 * u * u);
	enamel += vec3(0.64, 0.519, 0.374) * (0.48 * glint + 0.29 * stroke(abs(q.x) - 108.0, 2.67));
	enamel *= 1.0 - 0.38 * stroke(lip - 4.0, 4.25);
	vec3 copper = vec3(0.754, 0.501, 0.284) * (0.77 + 0.27 * u + glint);
	enamel = mix(enamel, copper, max(stroke(lip, 4.1), stroke(lip - 17.0, 2.01)));
	enamel += vec3(0.403, 0.318, 0.19) * stroke(lip + 2.0, 1.31);
	return mix(back, enamel, (1.0 - smoothstep(112.0, 114.0, abs(q.x))) * smoothstep(-4.8, -3.1, lip));
}

void fragment() {
	vec2 p = page(UV);
	float t = time_s;
	vec2 q = (p - vec2(735, 457)) * (1.032 - 0.032 * t) + vec2(735, 457);
	q.y += 12.0 * sin(t * 1.83);
	vec3 col;
	if (q.x < 1433.0) {
		float grit = speck(floor(q * 0.94));
		float gypsum = texture(surface, q / 1074.0).g - 0.44;
		float age = texture(surface, q / 414.0).g - 0.44;
		float light = window_light(q + 8.0 * gypsum, t);
		col = vec3(0.987, 0.858, 0.622) * drawing(q);
		col = chalk(col, q, grit);
		col *= 1.0 + gypsum * 0.51 + age * 0.36;
		col *= mix(vec3(0.619, 0.683, 0.879), vec3(1.084, 1.053, 1.011), light);
		col *= 1.0 - 0.44 * exp((q.x - 1433.0) * 0.041);
		col = peel(col, q, light, t);
	} else {
		col = jamb(q);
	}
	col = desk(col, q + (q - vec2(772, 403)) * 0.021 * (1.0 - t));
	COLOR = print_page(col, p);
}
