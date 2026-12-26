shader_type spatial;
render_mode unshaded;

uniform vec2 breeze;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 point;
varying vec3 normal;
varying vec2 pane;
varying vec2 size;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	pane = VERTEX.yz;
	size = vec2(length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}

vec3 evening(vec3 ray) {
	vec2 q = vec2(ray.z,ray.y + 0.27 * ray.x) / (1.24+abs(ray.x));
	q.x += 0.003 * breeze.x;
	float sky_height = smoothstep(-0.17,0.45,ray.y);
	vec3 sky = mix(vec3(0.93,0.65,0.47),vec3(0.24,0.55,0.83), sky_height);
	float vapour = 0.52 * texture(weather,q*vec2(1.23,2.3)).r +
		0.31*texture(weather,q*vec2(2.19,3.7)+0.17).r +
		0.17*texture(weather,q*vec2(5.59,8.1)).r;
	float cloud = smoothstep(0.47,0.61,vapour);
	float rim = smoothstep(0.48,0.53,vapour) * (1.0 - cloud);
	vec3 mist = mix(vec3(0.72,0.63,0.68),vec3(1.0,0.91,0.80),smoothstep(0.53,0.78,vapour));
	return mix(sky,mist,cloud) + rim * vec3(0.16,0.11,0.07);
}

void fragment() {
	vec3 v = normalize(point - CAMERA_POSITION_WORLD);
	vec2 edge = (0.5 - abs(pane)) * size;
	float film = texture(weather,pane * vec2(0.82,0.27)).r;
	float dusty = smoothstep(0.61,0.87,film);
	float reveal = smoothstep(0.023,0.077,min(edge.x,edge.y));
	float fresnel = 1.0 - abs(dot(v,normal));
	vec3 reflection = reflect(v, normal);
	reflection.y += 0.014 * (film - 0.5);
	float sun = smoothstep(0.81, 0.995, dot(reflection, normalize(vec3(0.8, 0.65, -0.40))));
	float ceiling = smoothstep(-0.27,0.38,reflection.y);
	vec3 sky = evening(reflection);
	vec3 reflection_color = mix(vec3(0.21,0.28,0.35),sky,0.39 + 0.61 * ceiling);
	reflection_color *= 0.48 + 0.52 * reveal;
	reflection_color += vec3(0.46,0.28,0.13) * sun;
	ALBEDO = reflection_color + 0.038*dusty;
	ALPHA = clamp(0.16 + 0.35 * fresnel * fresnel + 0.22 * sun + 0.042 * dusty + 0.22*ceiling,0.0,0.77);
}
