// Projection of light from the facing apartments onto a pane or a glazed tile.
vec3 reflected_arches(vec3 ray, vec3 point) {
	vec3 r = ray;
	r.y += 0.009 * sin(dot(point, vec3(7.2, 18.2, 5.3)));
	vec2 hit = point.zy + r.zy * min(25.0, 8.6 / (abs(r.x) + 0.12));
	float roof = 16.1 + 1.53 * cos(0.63 * hit.x);
	float sky = smoothstep(roof - 0.8, roof + 0.2, hit.y);
	vec2 q = hit / vec2(4.4, 3.2);
	vec2 edge = abs(fract(q) - 0.5);
	float wall = smoothstep(0.18, 0.27, edge.x) + smoothstep(0.23, 0.34, edge.y);
	float rail = smoothstep(0.08, 0.18, abs(fract(q.x * 13.0) - 0.5));
	float shade = smoothstep(0.42, 0.48, abs(fract(q.y + 0.29) - 0.5));
	float glare = smoothstep(0.24, 0.85, r.y + 0.25 * r.z);
	vec3 color = mix(vec3(0.16, 0.24, 0.29), vec3(0.89, 0.71, 0.50), min(1.0, wall));
	color *= 1.0 - shade * (0.24 + 0.24 * rail);
	color += vec3(0.17, 0.095, 0.046) * (0.6 + 0.4 * sin(hit.x + 0.75 * hit.y));
	return mix(color, vec3(0.66, 0.82, 0.97), max(sky,glare));
}
