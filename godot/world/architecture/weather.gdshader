shader_type spatial;
render_mode specular_disabled;
#include "reflection.gdshaderinc"

uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 plane;
varying vec3 extent;
varying vec3 local;
varying vec4 batch;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	plane = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	extent = 0.5 * scale + abs(NORMAL);
	local = VERTEX * scale;
	batch = INSTANCE_CUSTOM;
	if (batch.a < 0.5) { extent = vec3(0.15); local = vec3(0.0); }
}

float wash(vec2 at) {
	return texture(weather, at).r;
}

float fleck(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	float finish = floor(batch.r * 255.0 + 0.5);
	float seed = batch.b;
	vec3 axis = abs(plane);
	vec2 uv = axis.x > 0.7 ? pos.zy : (axis.y > 0.7 ? pos.xz : pos.xy);
	vec3 margin = extent - abs(local);
	float edge = min(margin.x, min(margin.y, margin.z));
	float roll = 1.0 - smoothstep(0.0, 0.013, edge);
	float stain = wash(uv * 0.123);
	float streak = wash(uv * vec2(0.64, 0.108));
	streak = mix(streak, stain, axis.y * 0.78);
	float grain = wash(uv * 1.72 + 0.041 * stain);
	vec2 rake = mat2(vec2(0.72, 0.694), vec2(-0.694, 0.72)) * uv;
	float brush = wash(rake * vec2(1.96, 0.39) + 0.097 * grain);
	float patches = 0.37 * stain + 0.24 * streak + 0.21 * grain + 0.18 * brush;
	float erosion = smoothstep(0.639, 0.83, grain * 0.48 + stain * 0.52 + 0.078 * roll);
	vec3 warm = vec3(0.889, 0.768, 0.675);
	vec3 cool = vec3(0.696, 0.695, 0.747);
	vec3 chalk = vec3(0.91, 0.86, 0.77);
	vec3 brick = vec3(0.66, 0.48, 0.39);
	vec3 color;
	vec3 fill = vec3(0.0);

	// Contact shadows under the slab and around the recessed reveals.
	vec2 bay = vec2(mod(-pos.z, 4.4) - 2.2, pos.y);
	if (pos.x < 0.0 && pos.z > -8.8) {
		bay.y += 0.97;
		if (pos.z > -4.4) bay.x -= 0.3;
	}
	bay.y = mod(bay.y, 3.2);
	float cover = smoothstep(2.42, 3.2, bay.y);
	float footing = 1.0 - smoothstep(0.0, 0.36, bay.y);
	float residence = smoothstep(0.0, 12.0, pos.y);
	float exposure = 0.83 + 0.17 * residence;
	float cavity = 1.0;

	if (finish < 3.0) {
		vec2 reveal = max(abs(bay - vec2(0.0, 1.68)) - vec2(1.0, 1.05), vec2(0.0));
		cavity -= 0.25 * (1.0 - smoothstep(0.0, 0.39, length(reveal))) * axis.x;
		cavity -= 0.12 * (cover + footing);
		color = mix(cool, warm, smoothstep(0.16, 0.74, patches));
		if (finish != 1.0) {
			vec2 tile = uv * (finish == 2.0 ? vec2(4.4, 6.6) : vec2(6.2, 4.6));
			vec2 softness = fwidth(tile);
			tile += 0.027 * (grain - 0.5);
			vec2 rim = abs(fract(tile) - 0.5);
			vec2 joint = smoothstep(0.473 - 0.51 * softness, 0.49 + softness * 0.51, rim);
			float detailed = 1.0 - smoothstep(0.16, 0.72, max(softness.x, softness.y));
			float glaze = fleck(floor(tile)) - 0.5;
			float bond = detailed * max(joint.x, joint.y);
			color = mix(color, cool, finish == 2.0 ? 0.48 : 0.11);
			color += glaze * detailed * 0.125;
			color = mix(color, vec3(0.45, 0.33, 0.25), 0.58 * bond);
		}
		color = mix(color, brick, 0.56 * smoothstep(0.63, 0.78, patches));
		color += (grain - 0.5) * 0.14;
	} else if (finish < 5.0) {
		color = finish == 3.0 ? mix(cool, warm, 0.73) : chalk;
		color = mix(color, brick, max(0.37 * erosion, smoothstep(0.70, 0.95, grain) * 0.22));
		color += (streak - 0.5) * 0.15;
		float column = 1.0 - smoothstep(0.7, 0.84, bay.y);
		cavity -= 0.23 * column * (1.0 - smoothstep(0.0, 0.28, margin.y));
	} else if (finish == 7.0) {
		vec3 r = reflect(normalize(pos - CAMERA_POSITION_WORLD), plane);
		vec3 reflected = reflected_arches(r, pos);
		color = mix(vec3(0.25, 0.26, 0.28), vec3(0.53, 0.56, 0.53), seed);
		color += 0.15 * (stain - 0.43);
		fill = reflected * (0.38 + 0.078 * seed);
		cavity = 0.74 + 0.26 * smoothstep(0.0, 0.091, edge);
	} else {
		if (finish == 5.0) color = vec3(0.212, 0.34, 0.277);
		else if (finish == 6.0) color = vec3(0.62, 0.61, 0.54);
		else if (finish == 8.0) color = vec3(0.21, 0.16, 0.12);
		else if (finish == 9.0) color = vec3(0.54, 0.32, 0.19);
		else if (finish == 10.0) color = vec3(1.0, 0.87, 0.68);
		else if (finish == 11.0) color = vec3(0.23, 0.43, 0.38);
		else if (finish == 12.0) color = vec3(0.35, 0.34, 0.31);
		else if (finish == 13.0) color = warm;
		else color = vec3(0.76, 0.56, 0.31);
		color = mix(color, vec3(0.63, 0.39, 0.21), 0.30 * erosion);
	}
	color *= batch.g * (0.955 + 0.069 * seed + 0.19 * (patches - 0.5));
	float impasto = smoothstep(0.32, 0.71, brush + 0.1 * (streak - 0.5));
	color += (impasto - 0.5) * vec3(0.067, 0.055, 0.04);
	color = mix(color, chalk, (finish == 5.0 ? 0.21 : 0.105) * roll);
	color *= cavity * exposure;

	// Sky in the shade, apricot light reflected from the opposite apartment.
	float east = step(0.0, pos.x);
	float upward = max(0.0, plane.y);
	float under = max(0.0, -plane.y);
	float projected = 0.48 + 0.22 * sin(pos.y * 1.34 - pos.z * 0.9 + 1.0)
		+ 0.21 * cos(0.93 * pos.z + 1.45 * pos.x) + 0.6 * (patches - 0.5);
	float orange = smoothstep(0.2, 0.81, projected);
	float warm_bounce = clamp(orange + east * 0.08 - upward * 0.47, 0.0, 1.0);
	vec3 sky = vec3(0.132, 0.136, 0.207);
	vec3 apricot = vec3(0.311, 0.156, 0.079);
	vec3 bounce = mix(sky, apricot, warm_bounce);
	bounce += upward * vec3(0.121, 0.161, 0.203);
	bounce += east * (0.44 + 0.56 * orange) * vec3(0.19, 0.121, 0.063);
	float sun = smoothstep(0.36, 0.68, projected + 0.03 * impasto);
	bounce += vec3(0.184, 0.08, 0.029) * sun * (0.34 + 0.66 * east);
	bounce += vec3(0.13, 0.069, 0.028) * under * smoothstep(0.21, 0.84, stain);
	bounce += roll * vec3(0.07, 0.052, 0.041);
	if (finish == 5.0 || finish == 11.0) {
		// Worn varnish catches a thin strip of cool light along the outer bead.
		fill += vec3(0.077, 0.12, 0.15) * (0.17 + 0.83 * roll);
	}
	ALBEDO = color * vec3(0.966, 0.913, 0.845) * (0.972 + 0.075 * plane.y);
	EMISSION = fill + color * bounce;
}

void light() {
	float lightness = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += (0.551 / PI) * ALBEDO * lightness * LIGHT_COLOR * ATTENUATION;
}
