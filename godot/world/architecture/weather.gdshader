shader_type spatial;
render_mode specular_disabled;
#include "reflection.gdshaderinc"
#include "plaster.gdshaderinc"

uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 plane;
varying vec3 extent;
varying vec3 local;
varying vec4 batch;

varying vec4 resident;

// Derive the unit key from the fixed instance origin, never the fragment.
// Adjacent components share a finish through folds, corners and return walls.
vec4 apartment(vec3 origin) {
	float bay = floor(-origin.z / 4.4);
	float rise = origin.x < 0.0 && origin.z > -8.8 ? 0.97 : 0.0;
	float level = floor((origin.y + rise + 0.38) / 3.2);
	vec4 id = vec4(bay,level,bay,level) + step(0.,origin.x)*vec4(9.,27.,19.,5.);
	id = fract(id * vec4(0.1099,0.1031,0.0973,0.1071));
	id += dot(id,id.wzxy+33.33);
	return fract((id.xzyw + id.zywx) * id.ywxz);
}

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	batch = INSTANCE_CUSTOM;
	resident = apartment(MODEL_MATRIX[3].xyz);
	if (batch.a > 0.99) {
		float thickness = min(scale.x, min(scale.y,scale.z));
		float radius = min(0.115 * thickness, batch.r < 0.018 ? 0.013 : 0.0052);
		VERTEX = 0.5 * sign(VERTEX) + (NORMAL - sign(VERTEX)) * radius / scale;
		extent = 0.5 * scale;
	} else {
		extent = 0.5 * scale + abs(NORMAL);
	}
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	plane = normalize(mat3(MODEL_MATRIX) * (NORMAL / (scale * scale)));
	local = VERTEX * scale;
	if (batch.a < 0.001) { extent = vec3(0.15); local = vec3(0.0); }
}

float wash(vec2 at) {
	return texture(weather, at).r;
}

float fleck(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

#include "kiln.gdshaderinc"

void fragment() {
	float finish = floor(batch.r * 255.0 + 0.5);
	float profile = floor(batch.a * 255.0 + 0.5);
	float wall_distance = 8.0 * batch.b - abs(pos.x);
	float seed = fract(floor(-pos.z / 4.4) * 0.727 + floor(pos.y / 3.2) * 0.372 + 0.112 * sign(pos.x));
	vec3 n = normalize(plane);
	vec3 axis = abs(n);
	vec3 texture_color = vec3(0.0);
	float chalk_roughness = 0.85;
	NORMAL = normalize(mat3(VIEW_MATRIX) * plane);
	vec2 uv = axis.x > 0.7 ? pos.zy : (axis.y > 0.7 ? pos.xz : pos.xy);
	vec3 margin = extent - abs(local);
	float edge = min(margin.x, min(margin.y, margin.z));
	if (batch.a > 0.99) {
		edge = max(min(margin.x,margin.y), min(max(margin.x,margin.y),margin.z));
	}
	float roll = 1.0 - smoothstep(0.0, 0.013, edge);
	float stain = wash(uv * 0.123);
	float streak = wash(uv * vec2(0.64, 0.108));
	streak = mix(streak, stain, axis.y * 0.78);
	float grain = wash(uv * 1.72 + 0.041 * stain);
	vec2 rake = mat2(vec2(0.72, 0.694), vec2(-0.694, 0.72)) * uv;
	float brush = wash(rake * vec2(1.96, 0.39) + 0.097 * grain);
	if (finish == 3.0 || finish == 4.0 || finish == 13.0) {
		vec3 weight = axis * axis;
		weight *= weight;
		weight /= max(0.0001,weight.x+weight.y+weight.z);
		vec3 transfer = pos * mix(0.83,1.16,resident.z) + resident.xwy;
		texture_color = limewash(transfer,weight,n,chalk_roughness);
		NORMAL = normalize(mat3(VIEW_MATRIX) * n);
		stain = 0.5 + 0.6 * texture_color.r;
		streak = 0.5 + texture_color.r;
		grain = 0.5 + texture_color.g;
		brush = 0.5 + texture_color.b;
	}
	float age = smoothstep(0.14,0.86,resident.y);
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
	float residence = smoothstep(0.0, 12.0, pos.y);
	float exposure = 0.83 + 0.17 * residence;
	float cavity = 1.0;

	if (finish == 0.0) {
		vec3 eye = normalize(pos - CAMERA_POSITION_WORLD);
		color = porcelain(uv, pos, plane, eye, stain, grain, brush, fill);
		cavity = recess(pos,bay,axis,profile);
		color = mix(color, brick, 0.41 * smoothstep(0.60, 0.78, patches));
		color += (grain - 0.5) * 0.087;
		fill *= cavity;
	} else if (finish < 5.0) {
		color = finish == 3.0 ? mix(cool, warm, 0.73) : chalk;
		color = mix(color, brick, max(0.37 * erosion, smoothstep(0.70, 0.95, grain) * 0.22));
		color += (streak - 0.5) * 0.15;
		// Oyster white, warm shell lime and the cooler aggregate seen at the coast.
		vec3 tint = mix(vec3(0.79,0.961,1.051), vec3(1.071,0.944,0.792),resident.x);
		color *= mix(vec3(1.0),tint,0.87) * mix(0.913,1.073,resident.w);
		vec2 course = vec2(pos.z + 0.79*pos.x,pos.y) + resident.zw;
		float mineral = wash(course*vec2(0.94,0.17)) + 0.14 * texture_color.r;
		float streaks = smoothstep(0.55,0.73,mineral);
		float lip = min(abs(bay.y-0.15),abs(bay.y-0.839));
		float deposits = (0.28 + 0.72 * exp(-lip*7.5)) * streaks * age;
		color = mix(color,vec3(0.48,0.338,0.207),0.53 * deposits);
		// A few households have picked out the cast lip in faded enamel.
		if (batch.a < 0.001 && (resident.w < 0.24 || resident.w > 0.82)) {
			float coat = 1.0 - smoothstep(0.012,0.021,abs(bay.y - 0.904));
			float floor_line = 1.0 - smoothstep(0.008,0.016,abs(bay.y - 0.052));
			vec3 edging = resident.w < 0.24 ? vec3(0.31,0.478,0.448) : vec3(0.969,0.906,0.757);
			color = mix(color,edging, max(coat,floor_line)*(0.84-0.42*streaks)*(1.0-axis.y));
		}
		chalk_roughness = clamp(chalk_roughness + 0.09*age,0.0,1.0);
		float pillar = smoothstep(0.14,0.18,bay.y)*(1.0-smoothstep(0.84,0.86,bay.y));
		float corner = 1.0 - smoothstep(-0.02,0.52,wall_distance);
		float seam = min(abs(bay.y - 0.155), abs(0.847-bay.y));
		cavity *= 1.0 - 0.39 * pillar * exp(-seam * 11.0);
		cavity *= 1.0 - 0.31 * corner * (0.58 + 0.42 * max(0.0, -plane.y));
		cavity *= 1.0 - 0.18 * smoothstep(2.2,2.77,bay.y) * exp(-abs(bay.y - 2.71)*12.0);
		float drip = min(abs(bay.y - 0.032),abs(bay.y - 3.055));
		if (profile < 0.5) cavity *= 1.0 - 0.27 * exp(-drip * 167.0);
		vec2 tray = max(abs(pos.xz - vec2(-4.30,-40.47)) - vec2(0.357,0.281),vec2(0.0));
		cavity *= 1.0 - 0.49 * exp(-length(vec3(tray, pos.y - 10.63)) * 21.0);
		color = mix(color,brick,0.31*smoothstep(0.63,0.82,grain + 0.17 * roll));
	} else {
		if (finish == 5.0) {
			color = mix(vec3(0.12,0.274,0.284),vec3(0.293,0.392,0.246),resident.w);
			color += vec3(0.124,0.111,0.069) * age * smoothstep(0.39,0.72,stain);
		}
		else if (finish == 6.0) color = vec3(0.62, 0.61, 0.54);
		else if (finish == 8.0) color = vec3(0.18, 0.118, 0.084);
		else if (finish == 9.0) color = vec3(0.54, 0.32, 0.19);
		else if (finish == 10.0) color = vec3(1.0, 0.87, 0.68);
		else if (finish == 11.0) {
			color = mix(vec3(0.141,0.339,0.362),vec3(0.361,0.457,0.271),resident.z);
			color = mix(color,vec3(0.53,0.638,0.618),0.53*age);
		}
		else if (finish == 12.0) color = mix(vec3(0.27,0.318,0.346),vec3(0.496,0.307,0.192),resident.z);
		else if (finish == 13.0) color = warm;
		else color = vec3(0.76, 0.56, 0.31);
		color = mix(color, vec3(0.63, 0.39, 0.21), 0.30 * erosion);
	}
	color *= 1.0 + 0.71*texture_color;
	if (finish == 8.0) {
		cavity *= smoothstep(-1.51,-0.02,wall_distance);
		color += vec3(0.20,0.123,0.054) * smoothstep(-0.68, -0.07,wall_distance);
	}
	color *= batch.g * (0.955 + 0.069 * seed + 0.19 * (patches - 0.5));
	float impasto = smoothstep(0.32, 0.71, brush + 0.1 * (streak - 0.5));
	color += (impasto - 0.5) * vec3(0.067, 0.055, 0.04);
	if (finish > 0.0) color = mix(color, chalk, (finish == 5.0 ? 0.24 : 0.105) * roll);
	color *= cavity * exposure;

	// Sky in the shade, apricot light reflected from the opposite apartment.
	float east = step(0.0, pos.x);
	float upward = max(0.0, plane.y);
	float under = max(0.0, -plane.y);
	float projected = 0.48 + 0.22 * sin(pos.y * 1.34 - pos.z * 0.9 + 1.0)
		+ 0.21 * cos(0.93 * pos.z + 1.45 * pos.x) + 0.6 * (patches - 0.5);
	float orange = smoothstep(0.2, 0.81, projected);
	float warm_bounce = clamp(orange + east * 0.08 - upward * 0.47, 0.0, 1.0);
	vec3 sky = vec3(0.102, 0.145, 0.212);
	vec3 apricot = vec3(0.281, 0.14, 0.062);
	vec3 bounce = mix(sky, apricot, warm_bounce);
	bounce += upward * vec3(0.121, 0.161, 0.203);
	bounce += east * (0.44 + 0.56 * orange) * vec3(0.166, 0.127, 0.077);
	float sun = smoothstep(0.36, 0.68, projected + 0.03 * impasto);
	bounce += vec3(0.13, 0.063, 0.038) * sun * (0.34 + 0.66 * east);
	bounce += vec3(0.13, 0.069, 0.028) * under * smoothstep(0.21, 0.84, stain);
	bounce += roll * vec3(0.092, 0.069, 0.041) * step(0.5, finish);
	if (finish == 5.0 || finish == 11.0) {
		// Worn varnish catches a thin strip of cool light along the outer bead.
		fill += vec3(0.077, 0.12, 0.15) * (0.17 + 0.83 * roll);
	}
	float angle = max(0.0,dot(reflect(normalize(pos-CAMERA_POSITION_WORLD),n),normalize(vec3(0.8,0.65,-0.4))));
	float kick = pow(angle,19.0) * (1.0 - 0.74*chalk_roughness);
	fill += vec3(0.36,0.215,0.092) * kick * cavity;
	ALBEDO = color * vec3(0.966, 0.913, 0.845) * (0.972 + 0.075 * plane.y);
	EMISSION = fill + color * bounce;
	if (finish == 8.0) EMISSION *= 0.33;
}

void light() {
	float lightness = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += (0.551 / PI) * ALBEDO * lightness * LIGHT_COLOR * ATTENUATION;
}
