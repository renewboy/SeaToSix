shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

uniform sampler2D swimmer : source_color, filter_linear, repeat_disable;

const vec3 SUNLIGHT = vec3(1.0, 0.81, 0.416);
const vec3 PEARL = vec3(1.0, 0.967, 0.793);
const float HORIZON = 514.0;

float glow(float x) {
	return exp(-x * x);
}

float seam(float x, float r) {
	return 1.0 - smoothstep(r - 0.73, r + 0.73, abs(x));
}

float caption(vec2 p) {
	float t = time_s;
	vec2 q = p - vec2(1178.0, 322.0);
	float side = step(0.0, q.x);
	float age = smoothstep(0.17, 0.8, t - side * 0.25);
	float small = smoothstep(-0.20, 0.33, t - side * 0.17);
	if (abs(q.y) < 129.0) {
		q.x -= (side - 0.5) * 229.0;
		float r = length(q * vec2(0.75, 1.0));
		float lift = 40.0 * (1.0 - age);
		q.y -= lift * (1.0 + 0.31 * sin(0.016 * p.x - 5.1 * t));
		float wave = sin(q.x * 0.032 - t * 5.1) * 18.0 + q.y;
		float appear = smoothstep(-45.0, 41.0, wave + (age - 0.5) * 332.0);
		return glyph(q, 2 + int(side), 188.0) * appear * (0.98 + 0.02 * cos(r * 0.05 - 4.0 * t));
	}
	q.y += 175.0;
	q.x -= (side - 0.5) * 86.0;
	q.y -= (1.0 - small) * 14.0;
	return glyph(q, int(side), 58.0) * small;
}

vec3 evening(vec2 p) {
	float t = time_s;
	vec2 a = p * vec2(0.0029, 0.0076) + vec2(0.039 * t, 0.0);
	float veil = grain(a) + 0.34 * grain(a * 2.01) + 0.13 * grain(a * 5.43);
	float warm = smoothstep(109.0, 533.0, p.y + 44.0 * veil);
	vec3 sky = mix(vec3(0.031, 0.135, 0.225), vec3(0.207, 0.481, 0.548), warm);
	sky += vec3(0.71, 0.349, 0.074) * glow((p.x - 633.0) / 479.0) * glow((p.y - 476.0) / 343.0);
	sky += vec3(0.066, 0.066, 0.055) * veil * warm;
	sky += SUNLIGHT * 0.18 * glow((p.y - 474.0) / 55.0);
	for (int i = 0; i < 3; i++) {
		float plane = float(i);
		float s = p.x * (0.0025 + 0.0012 * plane) + plane * 4.9;
		float height = 0.72 * grain(vec2(s, plane)) + 0.28 * grain(vec2(s * 2.31, 3.0)) + 0.083 * grain(vec2(4.41 * s));
		float hills = 518.0 - (178.0 - 51.0 * plane) * height * (0.51 + 0.41 * sin(1.11 * s + 1.7));
		vec3 coast = mix(vec3(0.124, 0.259, 0.384), vec3(0.037, 0.162, 0.216), plane * 0.5);
		coast += vec3(0.269, 0.188, 0.1) * glow((p.x - 608.0) / 467.0) + 0.04 * veil;
		sky = mix(sky, coast, smoothstep(-1.7, 2.1, p.y - hills));
	}
	// Distant window lights pick up in the last row of houses along the quay.
	float cell = floor(p.x / 25.0);
	float h = speck(vec2(cell, 19.0));
	float cap = 511.0 - 25.0 * h + abs(mod(p.x, 25.0) - 12.5) * 0.4;
	float house = smoothstep(-1.0, 2.0, p.y - cap) * smoothstep(0.16, 0.34, grain(vec2(cell * 0.15, 1.0)));
	sky *= 1.0 - 0.42 * house;
	vec2 light = vec2(mod(p.x, 25.0) - 13.0, p.y - 514.0 + 14.0 * h);
	sky += SUNLIGHT * (0.72 * glow(length(light * vec2(0.91, 1.23)) / 2.3) + 0.19 * glow(length(light) / 9.0)) * house;
	return sky;
}

vec3 flare(vec3 under, vec2 p, float energy) {
	float d = length(p);
	vec3 col = under + SUNLIGHT * (0.55 * glow(d / 47.0) + 0.237 * glow(d / 146.0)) * energy;
	float shine = glow(p.x * 0.47) * glow(p.y * 0.012) + glow(p.y * 0.48) * glow(p.x * 0.014);
	col += SUNLIGHT * (0.52 * shine + glow(d / 16.0)) * energy;
	col += PEARL * (1.0 - smoothstep(11.5, 14.0, d / (0.91 + 0.27 * energy))) * energy;
	return col;
}

vec3 water(vec2 p, float age, vec2 origin) {
	float t = time_s;
	vec2 r = (p - origin) * vec2(1.0, 2.73);
	float radial = length(r);
	float reach = radial - 443.0 * age;
	float ripple = sin(reach * 0.056) * glow((reach + 102.0) * 0.0077);
	float ring = smoothstep(0.0, 0.27, age) * smoothstep(0.0, 125.0, radial);
	float depth = max(0.0, p.y - HORIZON);
	vec2 uv = vec2(p.x / (36.0 + 0.053 * depth), 18.0 * log(1.0 + 0.032 * depth));
	uv.x += 0.48 * sin(p.y * 0.095 - 2.1 * t + 0.75 * sin(0.016 * p.x));
	float drift = grain(uv - vec2(0.66, 0.38) * air_s);
	float fine = grain(uv * vec2(2.6, 4.73) + 0.58 * air_s);
	float offset = 0.82 * drift + 0.18 * fine - 0.5;
	vec2 reflected = vec2(p.x + 46.0 * offset, HORIZON - 1.31 * depth + 102.0 * offset);
	reflected.y += (20.0 * ripple - 5.0) * ring;
	float lane = glow((p.x - 760.0 + offset * 194.0) / (281.0 - 0.15 * depth));
	vec3 blue = mix(vec3(0.16, 0.431, 0.483), vec3(0.015, 0.097, 0.179), smoothstep(0.0, 364.0, depth));
	blue += vec3(0.24, 0.281, 0.267) * offset;
	blue += vec3(0.861, 0.441, 0.18) * (0.65 + 0.94 * offset) * lane;
	blue += SUNLIGHT * (0.51 * lane + 0.074) * smoothstep(0.16, 0.32, offset);
	float title = caption(reflected);
	blue = mix(blue, PEARL, title * (0.29 + 0.32 * offset) * (1.0 - smoothstep(59.0, 336.0, depth)));
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float ridge = (reach + k * 61.0) + 7.0 * offset;
		float falloff = (1.0 - 0.218 * k) * (1.0 - smoothstep(192.0, 972.0, radial)) * smoothstep(0.0, 54.0, radial);
		falloff *= smoothstep(0.0, 0.25, age - 0.07 * k);
		blue *= 1.0 - 0.47 * glow((ridge + 8.0) * 0.094) * falloff;
		blue += (SUNLIGHT + 0.44 * offset) * (0.84 * glow(ridge * 0.19) + 0.23 * glow(ridge * 0.048)) * falloff;
	}
	return blue;
}

vec3 planks(vec3 under, vec2 p) {
	vec2 q = p - vec2(792.0, 552.0);
	q.x += 0.736 * q.y;
	q.y += 0.041 * q.x;
	float span = min(-q.x, q.y);
	vec2 uv = vec2(q.x - 0.736 * q.y, q.y * 2.13);
	uv += vec2(132.0, 91.0) * floor(q.y / 67.0);
	float oak = texture(surface, uv / 621.0).r;
	float slat = mod(q.y, 67.0);
	vec3 timber = vec3(0.83, 0.486, 0.269) * (0.58 + 0.91 * oak);
	timber *= 0.85 + 0.225 * q.x / 780.0;
	timber *= 1.0 - 0.69 * seam(slat - 2.0, 2.0) - 0.2 * seam(slat - 6.0, 3.3);
	timber += SUNLIGHT * (0.17 * seam(slat - 5.0, 1.2) + 0.23 * seam(span - 3.0, 2.5));
	vec2 nail = vec2(q.x + 18.0, slat - 45.0);
	timber *= 1.0 - 0.57 * seam(length(nail), 4.3);
	timber += 0.24 * seam(length(nail + vec2(-1.0, 1.0)), 1.5);
	timber *= 1.0 - 0.69 * glow(length((p - vec2(301.0, 654.0)) / vec2(352.0, 89.0)));
	timber *= 1.0 - 0.61 * glow(length((p - vec2(514.0, 637.0)) / vec2(121.0, 23.0)));
	float wood = smoothstep(-1.0, 1.0, span);
	under *= 1.0 - 0.33 * glow(span * 0.019);
	float fascia = min(-q.x + 32.0, q.y) - max(0.0, 32.0 - q.y);
	vec3 face = vec3(0.234, 0.122, 0.072) * (0.84 + 0.65 * oak);
	face *= 1.0 - 0.43 * seam(mod(q.y - 1.28 * q.x, 67.0) - 3.0, 2.9);
	under = mix(under, face, smoothstep(-1.0, 1.0, fascia));
	return mix(under, timber, wood);
}

void fragment() {
	vec2 p = page(UV);
	float t = time_s;
	float age = t - 0.52;
	float impact = smoothstep(0.0, 0.33, age);
	float linger = smoothstep(-0.35, 2.45, t);
	vec2 view = vec2(800.0, 450.0) + (p - vec2(800.0, 450.0)) * (1.032 - linger * 0.072);
	vec2 origin = vec2(835.0, 648.0);
	vec3 col;
	if (view.y < HORIZON) {
		col = evening(view);
		float title = caption(view);
		float gilded = smoothstep(211.0, 427.0, view.y + 17.0 * sin(t * 2.8 - view.x * 0.033));
		col = mix(col, mix(PEARL, vec3(1.0, 0.813, 0.501), gilded), title);
	} else {
		col = water(view, age, origin);
	}
	col = planks(col, view);
	vec2 uv = (view - vec2(269.0, 339.0)) / vec2(1265.8, 769.0) + 0.5;
	if (all(lessThan(abs(uv - 0.5), vec2(0.5)))) {
		vec4 pet = texture(swimmer, uv);
		float hearth = glow(length((view - origin) / vec2(255.0, 299.0)));
		vec3 bounce = mix(vec3(0.91, 0.906, 0.957), vec3(1.073, 1.0, 0.95), hearth * impact);
		col = col * (1.0 - pet.a) + pet.rgb * bounce;
	}
	float fall = min(age, 0.0);
	vec2 spark = origin + vec2(98.0 * fall, 993.0 * fall + 274.0 * fall * fall);
	spark += vec2(13.0 * sin(age * 4.3), -17.0 - 13.0 * sin(4.7 * age)) * impact;
	col = flare(col, view - spark, 0.79 + 0.42 * glow(age * 8.0) + 0.14 * sin(t * 8.1));
	vec2 reflection = (view - origin - vec2(0.0, 27.0)) * vec2(1.0, 0.49);
	col += SUNLIGHT * glow(length(reflection) * 0.032) * impact * (0.52 + 0.21 * sin(view.y * 0.37 + t * 3.14));
	COLOR = print_page(col, p);
}
