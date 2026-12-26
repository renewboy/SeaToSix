shader_type spatial;
render_mode unshaded;
#include "reflection.gdshaderinc"

varying vec3 point;
varying vec3 normal;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 v = normalize(point - CAMERA_POSITION_WORLD);
	vec3 reflection = reflect(v, normal);
	float glare = smoothstep(0.76, 0.97, dot(reflection, normalize(vec3(0.8, 0.65, -0.40))));
	vec3 sky = reflected_arches(reflection, point);
	ALBEDO = mix(vec3(0.53, 0.53, 0.48), sky, 0.73) + vec3(0.35, 0.22, 0.11) * glare;
	ALPHA = 0.48 + 0.29 * (1.0 - abs(dot(v, normal)));
}
