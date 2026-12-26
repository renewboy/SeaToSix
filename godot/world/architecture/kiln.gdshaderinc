// The facade is laid in 24 courses per storey. Resolve joints separately
// along both axes, so a foreshortened wall still shows its horizontal runs.
vec2 mortar(vec2 distance_to_seam, vec2 pixel) {
	vec2 radius = 0.017 + 0.089 * min(pixel, vec2(0.35));
	vec2 coverage = clamp((radius - distance_to_seam) / pixel + 0.5, 0.0, 1.0);
	coverage -= clamp((-radius - distance_to_seam) / pixel + 0.5, 0.0, 1.0);
	return coverage * (1.0 - smoothstep(vec2(0.32), vec2(0.88), pixel));
}

vec3 porcelain(vec2 uv, vec3 p, vec3 n, vec3 eye, float stain, float grain, float brush, out vec3 light) {
	vec2 q = uv * 7.5;
	vec2 pixel = max(vec2(0.002), fwidth(q));
	q += vec2(0.014,0.016)*(grain-0.5);
	vec2 phase = fract(q);
	vec2 d = min(phase, 1.0-phase);
	vec2 joint = mortar(d,pixel);
	float grout = max(joint.x, joint.y);
	float visible = 1.0 - smoothstep(0.31, 0.96, max(pixel.x, pixel.y));
	float variation = fleck(floor(q) + 5.21);
	float firing = fleck(floor(q) + 47.91);
	float glaze = mix(0.50, variation, visible);
	float clay = mix(0.50, firing, visible);
	vec3 chalk = vec3(0.887,0.813,0.728);
	vec3 jade = vec3(0.668,0.723,0.778);
	vec3 base = mix(chalk, jade, 0.22 + 0.50 * (1.0 - stain) + 0.26 * (clay - 0.5));
	base *= 0.87 + 0.23 * glaze + 0.048 * clay;
	vec3 grout_color = vec3(0.34,0.272,0.212) + 0.125 * grain;
	vec2 lip = mortar(d - 0.043, pixel + vec2(0.032));
	float bright = max(lip.y * step(0.5, phase.y),lip.x * step(phase.x,0.5));
	float dark = max(lip.y * step(phase.y,0.5),lip.x * step(0.5, phase.x));
	base *= 1.0 - 0.16 * dark;
	base = mix(base,grout_color,0.71 * grout);

	// The tiny changes of inclination from tile to tile break a reflected
	// roofline into individual pieces of light.
	vec2 tilt = vec2(glaze,clay)*0.108-0.054;
	tilt += (phase - 0.5) * 0.035 * visible;
	vec3 ray = reflect(eye,normalize(n + vec3(tilt.x, tilt.y, -tilt.x)));
	vec3 reflected = reflected_arches(ray,p);
	float fresnel = 1.0 - clamp(abs(dot(eye,n)),0.0,1.0);
	float sparkle = smoothstep(0.63, 0.86, glaze * 0.77 + brush * 0.37);
	float intensity = (0.063 + 0.145 * fresnel * fresnel) * (0.32 + 0.74 * clay);
	intensity += 0.17 * sparkle * smoothstep(0.25,0.71,stain);
	light = (1.0 - grout) * (reflected * intensity + vec3(0.215,0.167,0.112) * bright);
	return base;
}

// Distances to the nearest cast panel and recess. Broad sky occlusion and
// the darker tight joint below the lip are deliberately separate.
float recess(vec3 p, vec2 bay, vec3 axis, float profile) {
	float z = abs(bay.x);
	float side = 1.0-smoothstep(1.06, 1.38, z);
	float window_edge = length(max(abs(bay - vec2(0.0,1.686))-vec2(1.009,1.045),vec2(0.0)));
	float contact = 0.32 * exp(-window_edge * 10.7) + 0.17 * exp(-window_edge*3.2);
	float sill = max(0.0, 0.662-bay.y);
	contact += step(bay.y,0.667) * (0.31*exp(-sill*5.9)+0.12*exp(-sill*24.0)) * side;
	float fascia = (1.0 - smoothstep(1.14,1.85,z));
	float balcony = step(4.5,profile) * fascia;
	float lintel = 3.03 - bay.y;
	contact += (0.075 + 0.32*balcony) * exp(-max(0.0,lintel)*(3.1 - 1.62*balcony));
	contact += (0.29 + 0.2*balcony) * exp(-abs(lintel)*13.4);
	contact += (0.16 + 0.12*balcony) * exp(-bay.y*7.0);
	float style = mod(profile-1.0, 4.0)+1.0;
	if (style >= 3.0) contact += 0.15 * exp(-abs(2.91-bay.y)*2.1) * fascia;
	float joint = abs(2.2 - z);
	contact += 0.14 * exp(-joint*9.0);
	float corner = mix(1.0,0.75,axis.z);
	return max(0.21, 1.0 - min(contact,0.763)*corner);
}
