shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

uniform sampler2D swimmer : source_color, filter_linear, repeat_disable;

float swell(float r) {
	return exp(-r * r);
}

float pen(float d, float w) {
	return 1.0 - smoothstep(w - 0.81, w + 0.81, abs(d));
}

// Faded shop sign, painted with the same sun and three waves as the shutter.
float stamp(vec2 p) {
	float r = length(p);
	float rim = max(pen(r - 178.0, 5.5), pen(r - 164.0, 1.7));
	float disk = max(length(p + vec2(0.0, 9.0)) - 87.0, p.y + 9.0);
	float sun = 1.0 - smoothstep(-1.0, 1.0, disk);
	float a = atan(p.y, p.x + 0.001);
	float rays = pen(sin(a * 11.0) * 10.0, 2.0) * smoothstep(100.0, 102.0, r);
	rays *= (1.0 - smoothstep(122.0, 124.0, r)) * (1.0 - smoothstep(-24.0, -22.0, p.y));
	float sea = 0.0;
	for (int i = 0; i < 3; i++) {
		float y = p.y - 19.0 - 33.0 * float(i) - 8.4 * sin(p.x * 0.056 + float(i) * 0.66);
		sea = max(sea, pen(y, 5.2));
	}
	return max(rim, max(max(sun, rays), sea * (1.0 - smoothstep(137.0, 140.0, r))));
}

float lettering(vec2 p, float t, float grit) {
	vec2 q = p - vec2(661.0, 388.0);
	float layer = 0.0;
	if (abs(q.y) < 120.0) {
		float letter = clamp(floor(q.x / 158.0 + 2.0), 0.0, 3.0);
		q.x -= (letter - 1.5) * 158.0;
		float age = smoothstep(0.05, 0.59, t - letter * 0.14);
		float edge = q.y + mix(-96.0, 117.0, age) + 7.8 * sin(q.x * 0.052 + t * 3.8) + grit * 20.0;
		q.y -= 25.0 * (1.0 - age);
		layer = glyph(q, 2 + int(letter), 137.0) * smoothstep(-27.0, 31.0, edge);
	}
	q = p - vec2(428.0, 243.0);
	if (abs(q.y) < 46.0) {
		float i = step(0.0, q.x);
		float lift = smoothstep(-0.21, 0.26, t - i * 0.086);
		layer = max(layer, glyph(q - vec2((i - 0.5) * 62.0, 9.0 * (1.0 - lift)), int(i), 52.0) * lift);
		float bars = max(pen(q.y + 5.0, 3.0), pen(q.y - 6.0, 1.1));
		bars *= smoothstep(86.0, 88.0, q.x) * (1.0 - smoothstep(527.0, 529.0, q.x));
		layer = max(layer, bars * 0.69 * smoothstep(0.0, 0.66, t - (q.x - 85.0) * 0.0008));
	}
	return layer;
}

// The rails contain a steel channel and countersunk brass fasteners.
vec3 rail(vec3 color, vec2 p, float dirt) {
	float d = p.x;
	vec3 frame = vec3(0.075, 0.265, 0.292) * (1.07 + dirt * 0.51 + max(d, -112.0) * 0.002);
	float side = d + 119.0;
	vec3 slats = vec3(0.055, 0.166, 0.181) * (0.96 + 0.44 * dirt);
	float joint = mod(side, 105.0);
	slats *= 0.69 + 0.37 * smoothstep(4.0, 49.0, joint);
	slats += vec3(0.063, 0.124, 0.084) * pen(joint - 9.0, 3.0);
	slats *= 1.0 - 0.75 * pen(joint - 2.0, 2.0);
	frame = mix(slats, frame, smoothstep(-118.0, -111.0, d));
	frame += vec3(0.098, 0.124, 0.099) * (pen(d + 103.0, 6.4) + pen(d + 13.0, 8.3));
	frame += vec3(0.31, 0.33, 0.25) * (pen(d + 17.0, 1.8) + pen(d + 107.0, 1.5));
	frame *= 1.0 - 0.39 * pen(d + 98.0, 1.4) - 0.51 * pen(d + 2.0, 5.5);
	vec2 q = vec2(d + 58.0, mod(p.y + 40.0, 322.0) - 161.0);
	float r = length(q);
	frame *= 1.0 - 0.67 * (1.0 - smoothstep(17.0, 26.0, length(q - vec2(-3.0, 6.0))));
	vec3 brass = mix(vec3(0.51, 0.225, 0.071), vec3(1.0, 0.761, 0.362), smoothstep(-17.0, 12.0, q.x - q.y));
	brass += pen(r - 16.0, 1.3) * 0.22 + dirt * 0.36;
	brass *= 1.0 - 0.64 * pen(q.x + 0.92 * q.y, 2.2) * (1.0 - smoothstep(12.0, 14.0, r));
	frame = mix(frame, brass, 1.0 - smoothstep(17.0, 18.5, r));
	color *= 0.53 + 0.47 * smoothstep(-1.0, 26.0, d);
	return mix(frame, color, smoothstep(-1.0, 0.0, d));
}

float peak(float x, float t) {
	float drift = (x - 465.0 - 424.0 * t) * 0.0033;
	return 672.0 - (109.0 + 22.0 * sin(t * 4.0)) * swell(drift) + 24.0 * sin(0.0077 * x - t * 3.1);
}

vec3 shoal(vec2 p, vec3 color, float t) {
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float s = t - k * 0.39 - 0.14 * step(1.5, k);
		float x = 638.0 + 408.0 * s + 71.0 * sin(1.79 * s);
		float y = peak(x, t) + 13.0 + 37.0 * sin(s * 4.9 + 1.65 * k) + 93.0 * step(0.5, k) - 63.0 * step(1.5, k);
		float a = sin(s * 4.9 + 1.65 * k - 1.3) * 0.22;
		vec2 q = turn(p - vec2(x, y), a) / (1.0 - k * 0.132);
		if (q.x < -83.0 && q.x > -368.0 && abs(q.y) < 147.0) {
			// The flick of the tail leaves a succession of small, rising bubbles.
			float fall = (-q.x - 83.0) / 285.0;
			float row = floor(q.x / 32.0);
			float seed = speck(vec2(row, 41.0 + k));
			float lift = (seed - 0.52) * 101.0 - 64.0 * fall * fall + 12.0 * sin(11.0 * fall - 5.0 * t + k);
			vec2 orb = vec2(mod(q.x, 32.0) - 16.0, q.y - lift);
			float radius = 1.1 + 5.1 * seed;
			float rim = pen(length(orb) - radius, 0.82);
			float point = swell(0.46 * length(orb - vec2(0.41, -0.57) * radius));
			color += vec3(0.65, 0.81, 0.77) * (point + 0.48 * rim) * sin(PI * fall);
		}
		if (abs(q.x) > 168.0 || abs(q.y) > 94.0) continue;
		vec2 uv = q / vec2(324.0, 162.0) + 0.5;
		vec2 shadow = uv - vec2(-0.032, 0.083);
		shadow.y = (k + clamp(shadow.y, 0.0, 1.0)) / 3.0;
		color *= 1.0 - 0.35 * texture(swimmer, shadow).a;
		uv.y = (k + clamp(uv.y, 0.0, 1.0)) / 3.0;
		vec4 pigment = texture(swimmer, uv);
		color = color * (1.0 - pigment.a) + pigment.rgb;
	}
	return color;
}

void fragment() {
	vec2 p = page(UV);
	float t = time_s;
	float zoom = 1.05 - 0.046 * smoothstep(-0.35, 2.16, t);
	vec2 u = (p - vec2(800.0, 450.0)) * zoom;
	u.x += 49.0 * (t - 1.19);
	u /= max(0.6, 1.0 + 0.000092 * u.x);
	u.y += 0.078 * u.x + 154.0 * (1.0 - smoothstep(-0.35, 0.43, t));
	u += vec2(800.0, 450.0);
	float sea = peak(u.x, t);
	float pulse = swell((u.y - 985.0 + 1120.0 * t) * 0.0051);
	float kick = smoothstep(-0.29, 0.28, t) * 46.0;
	float rebound = max(t - 0.29, 0.0);
	kick += 15.0 * sin(26.0 * rebound) * exp(-8.0 * rebound);
	float weight = smoothstep(172.0, 408.0, u.x) * (1.0 - smoothstep(713.0, 1480.0, u.x) * 0.46);
	vec2 g = u;
	g.y += weight * (pulse * 36.0 + kick) + (672.0 - sea) * smoothstep(286.0, 702.0, u.y);
	vec2 grain_uv = g * vec2(0.0017, 0.00145);
	float plaster = texture(surface, grain_uv).r - 0.71;
	float streak = grain(g * vec2(0.031, 0.0033)) - 0.5;
	float fleck = grain(g * vec2(0.22, 0.12)) - 0.5;
	float dirt = plaster * 0.87 + streak * 0.16 + fleck * 0.13;
	float slat = mod(g.y + 6.0, 73.0);
	float curl = slat / 73.0;
	float seam = 1.0 - smoothstep(0.0, 4.5, min(slat, 73.0 - slat));
	float water = g.y - 577.0;
	float wet = smoothstep(-2.0, 1.0, water + dirt * 4.0);
	float stripe = max(pen(water + 23.0, 6.2), pen(water + 42.0, 2.8));
	vec3 ivory = mix(vec3(0.96, 0.846, 0.641), vec3(0.76, 0.852, 0.805), smoothstep(100.0, 655.0, g.y));
	vec3 pigment = mix(vec3(0.025, 0.577, 0.625), vec3(0.019, 0.184, 0.301), smoothstep(10.0, 307.0, water));
	vec3 enamel = mix(ivory, pigment, max(wet, stripe));
	vec2 emblem = g - vec2(1268.0, 304.0);
	float seal = stamp(emblem + 1.7 * dirt);
	vec3 ink = mix(vec3(0.04, 0.346, 0.369), vec3(0.857, 0.271, 0.133), 1.0 - smoothstep(-8.0, -7.0, emblem.y));
	enamel = mix(enamel, ink, seal * clamp(0.77 + dirt * 0.84, 0.22, 0.95));
	float letters = lettering(g, t, dirt);
	enamel = mix(enamel, vec3(0.013, 0.194, 0.247), letters);
	float worn = smoothstep(0.34, 0.48, -dirt + 0.27 * seam + 0.2 * abs(streak));
	enamel = mix(enamel, vec3(0.47, 0.245, 0.129), worn * 0.74);
	float metal = 1.09 - 0.17 * curl + 0.078 * sin(curl * 3.6) - 0.23 * swell((slat - 66.0) * 0.141);
	metal += 0.27 * swell((slat - 6.0) * 0.51) - 0.17 * swell((slat - 2.0) * 1.2);
	metal *= 1.0 - 0.6 * seam;
	vec3 col = enamel * (metal + dirt * 0.42 + 0.13 * pulse) + 0.08 * dirt;
	float wash = g.x * 0.0065 + air_s * 0.71 + 0.7 * sin(g.y * 0.019 - air_s * 2.1);
	col += vec3(0.115, 0.112, 0.080) * swell((slat - 10.5) * 0.18) * (0.65 + 0.39 * sin(wash));
	float caustic = sin(wash * 2.43 + 0.56 * cos(wash * 4.4)) + sin(u.y * 0.087 + 1.76 * sin(u.x * 0.029 + t));
	col += wet * vec3(0.148, 0.285, 0.265) * swell(caustic * 5.24) * (0.47 + 0.42 * cos(wash * 2.81));
	col += vec3(0.198, 0.267, 0.257) * swell((water - 6.0) * 0.36);
	col = shoal(u, col, t);
	col = rail(col, u - vec2(169.0, 0.0), dirt);
	float diagonal = u.x + 0.81 * u.y;
	float sun = smoothstep(321.0, 375.0, diagonal) * (1.0 - smoothstep(1663.0, 1704.0, diagonal));
	float awning = 1.0 - smoothstep(-6.0, 56.0, u.y + 0.091 * u.x - 86.0 + 19.0 * cos(u.x * 0.023));
	sun *= 1.0 - 0.66 * awning;
	col *= mix(vec3(0.55, 0.655, 0.78), vec3(1.05, 1.015, 0.972), sun);
	COLOR = print_page(col, p);
}
