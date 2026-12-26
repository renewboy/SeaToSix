shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

const vec3 RUSSET = vec3(0.735, 0.172, 0.11);
const vec3 MARINE = vec3(0.071, 0.252, 0.308);

float edge(float d, float width) {
	return 1.0 - smoothstep(width - 0.7, width + 0.7, abs(d));
}

float strand(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0));
}

// Cotton pulled out towards the two off-screen hands. The centre carries
// the large travelling crest, the shorter wrinkles converge at the grips.
vec2 sheet(vec2 p, float t, float slack) {
	vec2 q = p - vec2(800, 450);
	float x = q.x;
	float ends = smoothstep(180.0, 895.0, abs(x));
	float flutter = 41.0 * sin(0.0055 * x - 3.75 * t) + 12.0 * cos(0.014 * x + 2.77 * t);
	float weight = 0.236 + smoothstep(23.0, 439.0, abs(q.y)) * 0.94;
	float tug = sin(9.0 * (t - 0.35)) * exp(-3.0 * max(0.0, t - 0.35)) * (1.0 - slack);
	q.y += 63.0 * tug - (187.0 * slack + 19.0) * (1.0 - 0.92 * ends);
	q.y += (flutter + 35.0 * sin(x * 0.0045 + 1.92 * t + q.y * 0.0035)) * weight;
	q.y += 9.0 * sin(x * 0.0231 + 3.2 * t + q.y * 0.002) * ends;
	q.x += (29.0 * sin(q.y * 0.006 - 1.8 * t) + 7.0 * sin(0.018 * x - 1.8 * t)) * (0.32 + ends);
	q.x *= 1.0 + 0.26 * slack - 0.046 * tug;
	return q + vec2(800, 450);
}

// A folded band of cloth has a soft crest, a narrow trough and a broad
// return of reflected light. The two sides take different amounts of sun.
float ridge(float d) {
	return (1.0 / (1.0 + d * d) - 0.74 / (1.0 + 0.79 * (d - 1.82) * (d - 1.82)));
}

float pleats(vec2 p, float t) {
	vec2 q = p - vec2(800.0, 450.0);
	float x = q.x + 3.0 * sin(q.y * 0.039 + q.x * 0.005 + t);
	float y = q.y + 16.0 * sin(q.x * 0.009 + 2.53 * t);
	float distance_to_grip = max(0.0, 935.0 - abs(x));
	float taper = 0.15 + 0.0013 * distance_to_grip;
	float fan = (y - x * 0.105 + 11.0 * sin(3.0 * t + x * 0.017)) / taper;
	float pinch = 1.0 - smoothstep(120.0, 650.0, distance_to_grip);
	float value = ridge((fan + 220.0) / 42.0) - 0.68 * ridge((fan + 67.0) / 26.0);
	value += 0.78 * ridge((fan - 251.0) / 67.0) + 0.44 * ridge((fan - 91.0) / 21.0);
	value *= pinch;
	float a = y + 0.33 * x + 52.0 * sin(0.0035 * x + t * 1.61);
	float b = y - 0.29 * x - 18.0 * cos(0.0083 * x - t * 2.1);
	value += 0.83 * ridge((a + 367.0) / 61.0) + 0.32 * ridge((a + 257.0) / 36.0);
	value -= 0.58 * ridge((b - 279.0) / 67.0) + 0.23 * ridge((b - 185.0) / 22.0);
	float swell = x - 0.31 * y + 35.0 * sin(y * 0.008 - 1.4 * t) - t * 90.0;
	value += 0.66 * ridge((swell - 291.0) / 138.0) + 0.43 * ridge((swell + 614.0) / 128.0);
	return value;
}

float weave(vec2 q) {
	float flax = texture(surface, q / 740.0).r - 0.76;
	float thread = grain(q / vec2(45.0, 1.7)) + grain(q / vec2(1.6, 28.0)) - 1.0;
	return flax * 1.34 + thread * 0.052;
}

vec3 thread(vec3 cloth, vec3 dye, float d, float w, float along, float tension) {
	float braid = 0.9 + 0.11 * sin(along * 1.71 + d * 1.17);
	float sewing = mix(1.0, smoothstep(0.09, 0.23, abs(fract(along / 14.0) - 0.5)), tension);
	float cord = edge(d, w) * sewing;
	float shade = 1.0 - 0.24 * edge(d - 1.47, w + 0.7) * (0.52 + sewing * 0.48);
	vec3 silk = dye * braid + vec3(0.22, 0.19, 0.135) * edge(d + w * 0.44, w * 0.32);
	return mix(cloth * shade, silk, cord);
}

vec3 sew_letters(vec3 cloth, vec2 q, float t, float detail) {
	bool number = q.y < 292.0;
	float pitch = number ? 77.0 : 156.0;
	float em = number ? 59.0 : 131.0;
	float centre = number ? 1.0 : 2.5;
	float i = floor((q.x - 800.0) / pitch + centre);
	vec2 v = q - vec2(800.0 + (i - centre + 0.5) * pitch, number ? 239.0 : 393.0);
	if (abs(v.y) > em * 0.54 || i < 0.0 || i >= 2.0 * centre) return cloth;
	float angle = dot(v, vec2(0.8, 0.63));
	float satin = detail * sin(angle * 2.1 + 0.32 * sin(v.y * 0.41));
	float when = (number ? 0.155 + 0.072 * i : 0.325 + 0.107 * i);
	float reveal = smoothstep(0.0, 0.211, t - when - angle * 0.147 / em - satin * 0.012);
	int index = int(i) + (number ? 0 : 2);
	v += vec2(0.31, 0.31) * satin;
	float stitch = glyph(v, index, em);
	float rim = glyph(v - vec2(0.8, 1.1), index, em);
	float shadow = glyph(v - vec2(1.9, 2.43), index, em);
	vec3 floss = number ? RUSSET : MARINE;
	floss *= 1.0 + 0.102 * satin;
	floss += vec3(0.068, 0.071, 0.063) * (1.0 + satin);
	floss += vec3(0.18, 0.154, 0.134) * (stitch - rim);
	vec3 sewn = mix(cloth * (1.0 - 0.32 * shadow), floss, stitch);
	return mix(cloth, sewn, reveal);
}

// Follow the child's crooked triangular tail, short dorsal fin and three
// backstitches from the drawing on the fifth floor.
vec3 fish(vec3 cloth, vec2 p, float scale, float angle, vec3 dye, bool little, float progress) {
	vec2 q = turn(p, -angle) / scale;
	if (q.x < -143.0 || q.x > 92.0 || abs(q.y) > 76.0 || progress < 0.0) return cloth;
	q += 0.78 * (grain(q * 0.127) - 0.5);
	vec2 v = vec2(q.x, q.y / (0.509 + 0.129 * clamp(q.x / 80.0, -1.0, 1.0)));
	float body = length(v) - 80.0;
	float line = abs(body) * 0.68;
	vec2 root = vec2(-80, 0);
	vec2 top = vec2(-118.0, little ? -41.0 : -26.0);
	vec2 low = vec2(-126, 29);
	line = min(line, min(strand(q, root, top), min(strand(q, top, low), strand(q, low, root))));
	line = min(line, min(strand(q, vec2(-20, -35), vec2(-47, -56)), strand(q, vec2(-47, -56), vec2(12, -43))));
	vec2 gill = vec2(mod(q.x + 53.0, 23.0) - 11.5, q.y);
	if (q.x > -53.0 && q.x < 16.0) {
		line = min(line, strand(gill, vec2(5, -24), vec2(-6, 0)) + 1.04);
		line = min(line, strand(gill, vec2(-6, 0), vec2(5, 21)) + 1.1);
	}
	float eye = length(q - vec2(46, -7));
	line = min(line, eye - 2.86);
	float reveal = smoothstep(0.0, 0.132, progress - (q.x + 125.0) * 0.00082);
	float cross_stitch = edge(mod(q.x + 0.46 * q.y, 10.0) - 5.0, 1.0);
	vec3 sew = mix(cloth, dye, 0.29 * cross_stitch * (1.0 - smoothstep(-9.0, -4.0, body)));
	float twist = 0.5 + 0.5 * sin(1.21 * q.x + 1.48 * q.y);
	sew *= 1.0 - 0.24 * edge(line, 5.3);
	sew = mix(sew, dye * (0.86 + 0.24 * twist) + 0.148 * twist, edge(line, 3.67));
	sew = mix(sew, vec3(1.0, 0.92, 0.77), edge(length(q - vec2(44, -9)), 1.42));
	return mix(cloth, sew, reveal);
}

// The loose end of the red thread rises into a loop. Along its curved
// length the projected cross-section stays the same diameter.
float loop_thread(vec2 q, float t) {
	vec2 v = q - vec2(268.0, 593.0);
	float height = 90.0 + 7.0 * sin(3.73 * t);
	float width = 115.0 + 6.0 * cos(3.17 * t);
	float up = -v.y / height;
	v.x += (34.0 + 13.0 * cos(t * 2.3)) * up;
	if (up < 0.0) {
		float along = abs(v.x);
		float drop = 37.0 * sin(0.021 * along) * exp(-0.007 * along);
		drop += smoothstep(0.0, 211.0, along) * (37.0 + (1.0 - step(0.0, v.x)) * 26.0 * sin(t * 4.03 + v.x * 0.026));
		return (v.y - drop) * 0.89;
	}
	float k = abs(v.x) / width;
	if (up < 0.55) return (k - up * sqrt(1.0 - up)) * (0.654 + 0.59 * up) * width;
	float f = k * k - up * up * (1.0 - up);
	vec2 grad = vec2(2.0 * k / width, up * (3.0 * up - 2.0) / height);
	return f / max(0.00001, length(grad));
}

vec3 tide(vec3 linen, vec2 q, float t) {
	float low = 662.0 + 13.0 * sin(q.x * 0.018) + 7.0 * cos(q.x * 0.027 + 2.8);
	float distance_to_seam = q.y - low;
	if (q.y > 619.0) {
		linen = thread(linen, vec3(0.24, 0.502, 0.552), distance_to_seam, 1.9, q.x, 0.84);
		linen = thread(linen, vec3(0.275, 0.524, 0.56), distance_to_seam - 10.0, 1.32, q.x + 5.0, 0.79);
	}
	float lead = smoothstep(0.124, 1.36, t);
	float rise = smoothstep(-0.05, 0.1, lead - (1410.0 - q.x) * 0.000479);
	float free_length = 1.0 - smoothstep(371.0, 486.0, q.x);
	float cycle = (q.x - 703.0) / (q.x < 703.0 ? 222.0 : 276.0);
	float red = 622.0 - 12.0 * cos(TAU * cycle) - 11.0 * smoothstep(706.0, 1027.0, q.x);
	red += 8.0 * (1.0 - smoothstep(481.0, 717.0, q.x));
	float d = q.y - red;
	if (q.x < 479.0) {
		float loose = loop_thread(q, t);
		if (q.x < 367.0) d = loose;
		else if (q.y >= 593.0) d = mix(loose, d, smoothstep(367.0, 479.0, q.x));
		linen *= 1.0 - 0.19 * rise * edge(loop_thread(q - vec2(3, 7), t), 3.0) * free_length;
	}
	vec3 threadline = thread(linen, RUSSET, d, 2.54, q.x + 0.5 * free_length * (q.y - 627.0), 1.0 - free_length);
	linen = mix(linen, threadline, rise);
	linen = fish(linen, q - vec2(1102, 551), 0.99, -0.113, MARINE, false, t - 0.42);
	linen = fish(linen, q - vec2(812, 576), 0.91, 0.025, vec3(0.104, 0.382, 0.427), false, t - 0.57);
	linen = fish(linen, q - vec2(565, 586), 0.653, -0.183, RUSSET, true, t - 0.85);
	return linen;
}

vec3 cotton(vec2 q, float t, float folds, float detail) {
	float rim = min(q.y + 36.0, 772.0 - q.y);
	vec3 linen = vec3(0.986, 0.912, 0.784);
	if (rim < 98.0) {
		float tape = 1.0 - smoothstep(38.0, 39.5, rim);
		linen = mix(linen, vec3(0.431, 0.68, 0.678), 0.69 * tape);
		linen = mix(linen, vec3(0.145, 0.409, 0.446), 0.87 * (edge(rim - 13.0, 2.1) + edge(rim - 21.0, 1.1)));
		linen *= 1.0 - 0.25 * edge(rim - 39.0, 1.46) + 0.089 * edge(rim - 36.0, 2.1);
		linen = thread(linen, MARINE, rim - 50.0, 1.6, q.x, 1.0);
		linen *= 0.81 + 0.19 * smoothstep(0.0, 4.0, rim);
	}
	if (q.y < 488.0) linen = sew_letters(linen, q, t, detail);
	if (q.y > 427.0) linen = tide(linen, q, t);
	float sun = 1.0 - smoothstep(351.0, 962.0, length((q - vec2(742.0 + 144.0 * sin(air_s * 1.7), 173.0)) * vec2(0.85, 1)));
	vec3 light = mix(vec3(0.64, 0.683, 0.794), vec3(1.064, 1.025, 0.963), sun);
	float side = q.x - 0.81 * q.y + 115.0 * sin(0.002 * q.y + 1.15 * t);
	float light_ray = ridge((side - 742.0) / 203.0) + ridge((side + 278.0) / 158.0);
	light += vec3(0.317, 0.287, 0.23) * folds + vec3(0.143, 0.102, 0.031) * light_ray;
	light -= vec3(0.103, 0.109, 0.097) * (1.0 - smoothstep(-181.0, 178.0, side));
	light -= max(light - vec3(1.0), vec3(0)) * vec3(0.62, 0.51, 0.35);
	return linen * light * (1.0 + weave(q));
}

void fragment() {
	vec2 p = page(UV);
	float t = time_s;
	float slack = 1.0 - smoothstep(0.045, 0.415, t);
	vec2 q = sheet(p, t, slack);
	float folds = pleats(q, t);
	float detail = 1.0 - smoothstep(1.03, 1.85, fwidth(p.x));
	float rim = min(q.y + 36.0, 772.0 - q.y);
	vec3 col = vec3(0);
	if (rim > -2.0) {
		col = cotton(q, t, folds, detail);
	}
	if (rim < 1.0) {
		vec2 back = p + vec2(285.0, -439.0 - 51.0 * cos(p.x * 0.006 - 2.31 * t));
		float run = back.y - 302.0 - 87.0 * sin(0.0051 * back.x + 1.59 * t);
		float backing = pleats(back, air_s * 0.87);
		vec3 other = mix(vec3(0.395, 0.581, 0.622), vec3(0.267, 0.407, 0.461), smoothstep(-3.0, 3.0, run));
		other *= 0.93 + 0.48 * backing + 0.35 * ridge(run / 17.0) + weave(back);
		other *= 1.0 - 0.61 * exp(min(0.0, rim) / 65.0);
		if (q.y < -34.0) {
			float x = p.x + 0.105 * p.y;
			float slat = abs(mod(x + 50.0, 362.0) - 181.0);
			float pane = smoothstep(81.0, 384.0, x) * (1.0 - smoothstep(920.0, 1175.0, x));
			pane *= 0.59 + 0.41 * smoothstep(2.0, 57.0, slat);
			other = mix(vec3(0.574, 0.295, 0.177), vec3(1.053, 0.92, 0.69), pane);
			other += 0.136 * grain(p / 75.0);
		}
		col = mix(other, col, smoothstep(-1.1, 0.9, rim));
	}
	COLOR = print_page(col, p);
}
