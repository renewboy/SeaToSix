// A pane reflects the sunlit opposite wall, broken up by the old glass.
vec3 reflected_arches(vec3 ray, vec3 point) {
	vec3 r = ray;
	r.y += 0.006 * sin(dot(point, vec3(7.2, 18.2, 5.3)));
	vec2 q = vec2(r.z, r.y) / (abs(r.x) + 0.18);
	q += 0.007 * sin(33.0 * q.yx + q);
	vec2 grid = abs(fract(q * vec2(2.7, 2.95) + vec2(0.25, 0.2)) - 0.5);
	float lintel = smoothstep(0.35, 0.43, grid.y);
	float jamb = smoothstep(0.22, 0.31, grid.x);
	float glare = smoothstep(0.25, 0.76, r.y + 0.26 * r.z);
	float pane = max(jamb, lintel);
	vec3 wall = mix(vec3(0.19, 0.25, 0.24), vec3(0.71, 0.58, 0.41), pane);
	wall += vec3(0.24, 0.18, 0.11) * smoothstep(0.18, 0.24, q.y - q.x * 0.28);
	return mix(wall, vec3(0.66, 0.84, 0.96), glare);
}
