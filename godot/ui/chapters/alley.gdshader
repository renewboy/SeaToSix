shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

uniform sampler2D swimmer : source_color, filter_linear, repeat_disable;

float thread(float d, float r) {
	return 1.0 - smoothstep(r - 0.69, r + 0.69, abs(d));
}

float puff(float x) {
	return exp(-x * x);
}

float rectangle(vec2 q, vec2 h, float r) {
	vec2 b = abs(q) - h + r;
	return length(max(vec2(0.0), b)) + min(max(b.x, b.y), 0.0) - r;
}

float rope_height(float x) {
	return 158.0 - 0.000073 * (x - 660.0) * (x - 660.0) + 3.0 * sin(time_s * 2.4);
}

vec3 scenery(vec2 p) {
	float air = grain(p * 0.006) + 0.46 * grain(p * 0.016);
	float cloud = smoothstep(0.59, 0.92, air - p.y * 0.00051);
	vec3 sky = mix(vec3(0.16, 0.551, 0.707), vec3(0.965, 0.862, 0.724), smoothstep(-174.0, 578.0, p.y));
	sky = mix(sky, vec3(0.894, 0.929, 0.897), cloud * 0.55);
	float horizon = 547.0;
	float coast = grain(vec2(p.x * 0.011, 0.47)) + 0.33 * grain(vec2(p.x * 0.037, 4.25));
	float hills = horizon - 57.0 - 103.0 * sin(p.x * 0.006 - 0.83) - 49.0 * coast;
	float ridge = hills - 37.0 + 15.0 * sin(p.x * 0.019);
	sky = mix(sky, vec3(0.587, 0.726, 0.746) + 0.07 * air, smoothstep(-4.0, 4.0, p.y - ridge));
	sky = mix(sky, vec3(0.345, 0.586, 0.673) + 0.12 * air, smoothstep(-5.0, 5.0, p.y - hills));
	float depth = max(p.y - horizon, 0.0);
	vec2 sea_uv = vec2(0.024 * p.x - 0.57 * time_s, 30.0 * log(1.0 + depth * 0.05));
	float sea = grain(sea_uv + 0.29 * time_s);
	float path = puff((p.x - 897.0) * 0.013);
	vec3 water = mix(vec3(0.368, 0.757, 0.772), vec3(0.067, 0.403, 0.545), smoothstep(0.0, 375.0, depth));
	water += 0.16 * sea + vec3(0.46, 0.319, 0.151) * path * smoothstep(0.46, 0.63, sea);
	sky = mix(sky, water, smoothstep(horizon - 2.0, horizon + 2.0, p.y));
	sky += vec3(0.205, 0.121, 0.041) * puff(length((p - vec2(908.0, 357.0)) / vec2(259.0, 548.0)));
	return sky - 0.67 * max(sky - 0.94, 0.0);
}

// Four strands twist round a common core. Their pace follows the sag of the line.
vec3 line_at(vec2 p, vec3 sky) {
	float y = p.y - rope_height(p.x);
	float s = p.x * 0.392 + y * 0.47;
	float twist = 0.85 * sin(s);
	float fuzz = grain(p * vec2(0.097, 0.66));
	float d = y - twist + 1.5 * (fuzz - 0.5);
	float strand = 0.063 * sin(5.0 * s + 1.2 * fuzz) + 0.23 * sin(s) + 0.045 * cos(3.0 * s);
	vec3 hemp = mix(vec3(0.31, 0.187, 0.115), vec3(0.955, 0.74, 0.438), smoothstep(-8.0, 6.0, -d));
	hemp *= 0.91 + strand + 0.16 * fuzz;
	hemp += vec3(0.64, 0.503, 0.283) * thread(d + 8.3, 1.2);
	return mix(sky, hemp, thread(d, 10.0));
}

vec3 peg(vec3 under, vec2 p, float x, float incline, float age) {
	vec2 q = p - vec2(x, rope_height(x));
	float t = 0.014 * cos(time_s * 1.93 + x);
	q = turn(q, incline + t);
	if (q.x < -55.0 || q.x > 45.0 || abs(q.y) > 172.0) return under;
	// Offset jaw behind the front blade.
	float blade = rectangle(q + vec2(0.0, 32.0), vec2(18.0, 108.0), 3.8);
	float jaw = rectangle(turn(q + vec2(8.0, 24.0), -0.095), vec2(18.0, 102.0), 3.8);
	vec3 body = mix(vec3(0.38, 0.168, 0.064), vec3(0.675, 0.408, 0.158), smoothstep(-33.0, -18.0, q.x));
	under = mix(under, body, 1.0 - smoothstep(-1.0, 1.0, jaw));
	float wood = grain(q * vec2(0.162, 0.012) + age) + 0.33 * grain(q * vec2(0.67, 0.043));
	vec3 bamboo = mix(vec3(0.671, 0.351, 0.112), vec3(0.943, 0.688, 0.345), 0.76 * wood + q.x * 0.008);
	bamboo *= 0.83 + 0.23 * smoothstep(-27.0, 47.0, -q.y) + 0.086 * age;
	bamboo += 0.33 * thread(q.x - 15.3, 1.2) + 0.15 * thread(blade + 2.0, 0.74);
	bamboo *= 1.0 - 0.21 * thread(q.x + 14.0, 1.4) - 0.21 * thread(q.y + 45.0, 2.3);
	under = mix(under, bamboo, 1.0 - smoothstep(-0.8, 0.8, blade));
	vec2 coil = q + vec2(13.0, 27.0);
	float ring = thread(length(coil) - 9.4, 2.1);
	float clip = max(rectangle(q + vec2(2.0, 18.0), vec2(19.0, 2.4), 1.8), -q.x - 11.0);
	float wire = max(ring, 1.0 - smoothstep(-0.8, 0.8, clip));
	vec3 steel = mix(vec3(0.135, 0.177, 0.207), vec3(0.925, 0.83, 0.607), smoothstep(-0.85, 1.0, cos(q.x * 0.29 + q.y * 0.9)));
	return mix(under, steel, wire);
}

// The embroidered red fish is held in fabric coordinates, as are the lettering and border.
vec3 red_tail(vec3 cloth, vec2 p, float light, float nap) {
	vec2 q = turn(p - vec2(421.0, 489.0), 0.29);
	q.y += 0.0023 * q.x * (q.x + 3.4);
	float body = (length(q / vec2(64.0, 34.0)) - 1.0) * 35.0;
	float fin = (length((q + vec2(15.0, 30.0)) / vec2(26.0, 13.0)) - 1.0) * 12.0;
	float bottom = (length((q + vec2(8.0, -30.0)) / vec2(16.0, 10.0)) - 1.0) * 10.0;
	float tail = max(abs(q.y + 3.0) + 0.69 * (q.x + 41.0), -q.x - 77.0 - 0.45 * abs(q.y + 3.0));
	float d = min(min(body, fin), min(bottom, tail)) + 0.98 * nap;
	float floss = sin(2.41 * (q.y + q.x * 0.22) + nap * 0.5);
	vec3 silk = vec3(0.847, 0.243, 0.115) * (0.87 + 0.29 * light + 0.085 * floss);
	silk += vec3(0.209, 0.163, 0.117) * thread(d + 2.0, 1.45);
	float gill = thread(length((q - vec2(64.0, -1.5)) * vec2(0.83, 1.0)) - 38.0, 1.4);
	float scale = thread(length(vec2(mod(q.x, 15.0) - 7.5, q.y * 0.43)) - 6.6, 1.2);
	scale *= 1.0 - smoothstep(19.0, 29.0, abs(q.x + 11.0));
	silk += vec3(0.26, 0.225, 0.164) * max(gill, 0.89 * scale);
	silk = mix(silk, vec3(0.994, 0.925, 0.727), thread(length(q - vec2(41.0, -7.0)), 5.0));
	cloth *= 1.0 - 0.24 * puff((d - 1.5) * 0.35);
	cloth = mix(cloth, silk, 1.0 - smoothstep(-1.0, 1.0, d));
	float bubbles = max(thread(length(q - vec2(84.0, -5.0)) - 6.0, 1.9), thread(length(q - vec2(104.0, -26.0)) - 3.8, 1.7));
	return mix(cloth, silk, bubbles * 0.8);
}

float title_at(vec2 tex) {
	vec2 q = tex - vec2(340.0, 298.0);
	float t = time_s;
	if (abs(q.y) < 85.0) {
		float id = clamp(floor(q.x / 144.0 + 1.5), 0.0, 2.0);
		q.x -= 144.0 * (id - 1.0);
		float a = smoothstep(0.02, 0.69, t - id * 0.203);
		float edge = 232.0 * (a - 0.5) - q.x - 0.22 * q.y + 5.0 * sin(q.y * 0.41);
		q.y += (1.0 - a) * 23.0;
		return glyph(q, 2 + int(id), 125.0) * smoothstep(-24.0, 29.0, edge);
	}
	q.y += 129.0;
	if (abs(q.y) > 37.0) return 0.0;
	float i = step(0.0, q.x);
	float reveal = smoothstep(-0.16, 0.23, t - 0.15 * i);
	float numeral = glyph(q - vec2(64.0 * (i - 0.5), 8.0 * (1.0 - reveal)), int(i), 53.0);
	float dash = thread(mod(q.x + 0.3 * sin(q.y), 14.0) - 7.0, 4.8);
	float band = thread(q.y + 2.0, 1.92) * thread(abs(q.x) - 125.0, 45.0);
	return max(numeral, dash * band) * reveal;
}

vec3 handkerchief(vec3 cloth, vec2 tex, float light, float nap) {
	float a = title_at(tex);
	if (a > 0.0) {
		float stitch = sin((tex.x + 0.35 * tex.y) * 1.84 + 0.13 * nap);
		float bump = title_at(tex + 1.23) - title_at(tex - 1.23);
		vec3 silk = vec3(0.041, 0.19, 0.279) * (0.81 + 0.42 * light) + 0.038 * stitch - 0.079 * bump;
		cloth = mix(cloth, silk, a);
	}
	return red_tail(cloth, tex, light, nap);
}

vec3 linen(vec3 back, vec2 p, float x0, float width, bool hanky) {
	float t = time_s;
	float x = p.x - x0;
	float y = p.y - rope_height(p.x) + 9.0;
	float v = max(0.0, y * 0.00144);
	float u = x / width;
	float w = smoothstep(0.0, 0.92, v);
	float wind = sin(2.5 * t + 0.75 * cos(u * 2.3)) + 1.26 * puff((t - 0.38) * 3.7);
	// Only the free edge can move sideways. Creases fan out from each peg.
	float pull = v * (56.0 + wind * 25.0 + 16.0 * sin(v * 5.0 + t * 2.3));
	x += pull + w * 6.2 * sin(u * 19.0 - 3.8 * v + 1.6 * t);
	u = x / width;
	float sag = 4.0 * (u - 0.045) * (0.955 - u);
	float top = max(sag * 27.0, abs(sag) * 15.0);
	float gust = 2.56 * mix(t,air_s,.58) + 6.3 * v + 1.54 * sin(5.0 * u + t);
	float phase = 14.9 * u + 1.72 * sin(5.1 * u + v * 2.1 + t) + 0.97 * sin(gust) + t;
	float fold = sin(phase) + 0.44 * cos(phase * 1.92 + 1.63 * v) + 0.24 * sin(8.0 * u + gust + 0.23 * t);
	float lip = y - top * puff(1.27 * v) - v * (15.5 * fold + 19.0 * sin(4.5 * u + t) + 25.0 * wind);
	float length_y = hanky ? 637.0 + 2.94 * sin(0.16 * x) : 1440.0;
	vec2 inset = min(vec2(x, lip), vec2(width - x, length_y - lip));
	float edge = min(inset.x, inset.y);
	if (edge < -2.0) return back;
	float along = inset.x < inset.y ? lip : x;
	vec2 tex = vec2(x, lip);
	float nap = texture(surface, tex / 612.0).r - 0.683;
	float fiber = grain(tex * vec2(0.83, 0.162)) - 0.5;
	float d = min(abs(x - width * 0.045), abs(x - width * 0.955));
	float fan = d / max(26.0, 48.0 + y);
	float ribs = 0.49 * sin(fan * 19.0 + 0.95 * cos(fan * 9.0) + v * 3.0) + 0.22 * sin(fan * 39.0);
	ribs *= exp(-0.0032 * max(y, 0.0)) * puff(fan * 0.86);
	float slope = 0.32 * cos(phase) - 0.21 * sin(phase * 1.92 + 1.63 * v) + 0.16 * sin(gust) + ribs;
	float light = 0.61 + 0.63 * slope + 0.06 * v + 0.14 * sin(gust * 0.77 + 0.56 * u);
	light += 0.105 * cos(9.0 * u - 6.0 * v) + 0.043 * cos(26.0 * u - 1.8 * t + gust * 0.56);
	light = smoothstep(-0.04, 1.24, light);
	vec3 dark = hanky ? vec3(0.606, 0.618, 0.705) : vec3(0.395, 0.537, 0.661);
	vec3 flax = mix(dark, vec3(0.966, 0.885, 0.763), light);
	flax += vec3(0.029, 0.064, 0.115) * smoothstep(0.6, 1.0, light);
	flax += vec3(0.009, 0.022, 0.048) * smoothstep(0.03, 0.38, v);
	if (!hanky) {
		// The projected humpback swims behind the bed linen only.
		float nose = 846.0 + 201.0 * t + 31.0 * sin(t * 2.1);
		vec2 at = p - vec2(nose, 412.0 - 91.0 * sin(1.64 * t - 0.63));
		at += vec2(3.3 * fold + 7.4 * slope, 4.1 * slope + 0.31 * nap);
		vec2 uv = (at / 2.51 + vec2(1050.0, 350.0)) / vec2(1100.0, 700.0);
		vec4 ink = texture(swimmer, uv);
		// Sun enters the gap between the bedsheet and the handkerchief.
		// Diffuse the projected dye only. The weave and stitches stay in focus.
		float fringe = min(inset.x, lip);
		float airy = 1.0 - smoothstep(0.0, 58.0, fringe + 3.3 * fiber);
		if (airy > 0.001) {
			vec2 d_uv = (1.3 + 9.1 * airy) / vec2(2761.0, 1757.0);
			vec4 side = texture(swimmer, uv + vec2(d_uv.x, 0.0)) + texture(swimmer, uv - vec2(d_uv.x, 0.0));
			side += texture(swimmer, uv + vec2(0.0, d_uv.y)) + texture(swimmer, uv - vec2(0.0, d_uv.y));
			vec4 corners = texture(swimmer, uv + d_uv) + texture(swimmer, uv - d_uv);
			corners += texture(swimmer, uv + vec2(-d_uv.x, d_uv.y)) + texture(swimmer, uv + vec2(d_uv.x, -d_uv.y));
			ink = mix(ink, (4.0 * ink + side * 2.0 + corners) / 16.0, airy);
		}
		float dye = 0.90 * (1.0 - airy) * smoothstep(19.0, 57.0, lip);
		vec3 blue = (ink.rgb / max(ink.a, 0.031)) * (0.79 + 0.39 * light) + vec3(0.028, 0.048, 0.068);
		flax = mix(flax, blue, dye * ink.a);
	}
	flax += 0.029 * fiber + 1.11 * nap;
	float hem = thread(edge - 21.0, 1.3);
	float dart = smoothstep(-0.87, 0.19, sin(0.82 * along + 1.6 * fiber));
	flax *= 0.899 + 0.101 * smoothstep(20.0, 23.0, edge);
	flax += vec3(0.203, 0.172, 0.127) * thread(edge - 2.3, 2.1);
	flax += 0.131 * thread(edge - 18.7, 1.73);
	flax -= hem * (0.078 + 0.111 * dart);
	if (hanky) {
		float braid = thread(edge - 13.0 + 2.88 * sin(0.29 * along), 1.47);
		flax = mix(flax, vec3(0.738, 0.236, 0.116), max(braid, dart * hem) * 0.83);
		flax = handkerchief(flax, tex, light, fiber);
	}
	float shadow = rectangle(vec2(d - 0.22 * y, y - 36.0), vec2(20.0, 49.0), 9.0);
	flax *= 0.72 + 0.28 * smoothstep(-10.0, 13.0, shadow);
	flax *= 0.83 + 0.17 * smoothstep(-1.0, 14.0, edge + inset.y);
	return mix(back, flax, smoothstep(-1.3, 1.2, edge + 1.4 * fiber));
}

void fragment() {
	vec2 p = page(UV);
	float t = time_s;
	vec2 q = (p - vec2(800.0, 450.0)) * (1.04 - 0.063 * smoothstep(-0.35, 2.45, t));
	q += vec2(800.0 + 36.0 * sin(t * 1.42 - 1.1), 446.0 + 13.0 * sin(1.84 * t));
	vec3 col = scenery(q);
	col = line_at(q, col);
	col = linen(col, q, -205.0, 1112.0, false);
	col = linen(col, q, 981.0, 680.0, true);
	col = peg(col, q, -154.96, 0.18, 0.32);
	col = peg(col, q, 856.96, -0.111, 0.91);
	col = peg(col, q, 1011.6, 0.142, 0.3);
	col = peg(col, q, 1630.4, -0.236, 0.11);
	COLOR = print_page(col, p);
}
