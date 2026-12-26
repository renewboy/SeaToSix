shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 breeze;
varying float sunlight;
varying float variant;

void vertex() {
	float t = breeze.x * 1.16;
	float motion = sin(VERTEX.z*4.6-t) + 0.3*cos(t*1.47+UV.x*14.0);
	float depth = (0.009+0.008*breeze.y) * UV.y;
	VERTEX.x += depth * motion;
	VERTEX.z += depth * 0.72 * sin(t+VERTEX.y);
	sunlight = 0.31 + 0.29 * UV.y + 0.21 * UV2.x + 0.05 * motion;
	variant = UV2.y;
}

void fragment() {
	vec2 st = UV * vec2(46.0,122.0);
	vec2 f = abs(fract(st)-0.5);
	vec2 pixel = max(fwidth(st),vec2(0.001));
	vec2 grid = clamp((0.087-f) / pixel + 0.5, 0.0, 1.0) - clamp((-0.087-f) / pixel + 0.5, 0.0, 1.0);
	grid = mix(grid,vec2(0.18),smoothstep(vec2(0.26),vec2(0.72),pixel));
	float weave = max(grid.x,grid.y);
	float ribbon = 1.0 - smoothstep(0.004,0.011,abs(UV.y-0.903));
	float hem = smoothstep(0.962,0.978,UV.y) + smoothstep(0.951,0.982,UV.x);
	vec3 linen = COLOR.rgb * (sunlight + 0.13);
	linen += vec3(0.17,0.115,0.062) * weave;
	ALBEDO = mix(linen,vec3(0.56,0.67,0.65),ribbon * step(2.1,variant));
	ALPHA = clamp(0.42+0.44*weave+0.28*hem+0.29*ribbon, 0.0, 0.95);
}
