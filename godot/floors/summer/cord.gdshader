shader_type spatial;
uniform vec3 pull;
uniform float swing;

void vertex() {
	VERTEX += pull*UV.x;
	VERTEX.x += swing*4.*UV.x*(1.-UV.x);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .42;
	EMISSION = COLOR.rgb*.06;
}
