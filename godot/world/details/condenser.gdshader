shader_type spatial;
render_mode cull_disabled;

uniform float clock;
uniform sampler2D powder_map : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 casing;
varying float patina;

void vertex() {
	casing = vec3(abs(VERTEX.x),VERTEX.yz);
	patina = fract(MODEL_MATRIX[3].z * 0.1167);
	if (UV2.x > 0.5) {
		float angle = clock * (3.43 + 2.9*patina) * step(0.33,patina);
		mat2 spin = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		vec2 hub = vec2(0.0,0.118);
		VERTEX.yz = spin*(VERTEX.yz-hub)+hub;
		NORMAL.yz = spin*NORMAL.yz;
	}
}

void fragment() {
	vec3 p = casing;
	vec3 powder = COLOR.rgb;
	float edge = min(0.287-abs(p.y),0.41-abs(p.z));
	vec2 paint_uv = vec2(p.z+.79*p.x,p.y-.39*p.x) + vec2(.57,.89)*patina;
	float grain = 3.7*(texture(powder_map,paint_uv*1.72).r-.488);
	float runs = texture(powder_map,paint_uv*vec2(1.06,.18)).r - .488;
	float fleck = clamp(.52+3.2*runs+.3*grain,.0,1.);
	float scour = 0.57 + 0.25*sin(p.z*54.0 + p.x*36.0 + patina) + 0.18*sin(p.z*163.0);
	float streak = smoothstep(0.10,0.30,-p.y) * (0.21 + 0.54*scour + 0.25*fleck);
	float trim = 1.0 - smoothstep(0.0,0.027,abs(edge));
	float drum = length(p.yz-vec2(0.0,0.118));
	float contact = (1.0 - smoothstep(0.017,0.064,abs(drum-0.231))) * step(0.39,p.x);
	float layer = smoothstep(0.51,0.80,powder.r);
	float warmth = (0.33*patina+0.31*streak+0.15*trim+0.08*fleck)*layer;
	float grazing = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
	vec3 color = mix(powder,powder*vec3(0.88,0.772,0.62),warmth);
	color *= 0.982 + 0.09 * grain + .54*runs - 0.095 * contact - 0.075*streak;
	ALBEDO = color*(0.95-0.16*layer);
	EMISSION = color*(0.075 + 0.028*layer + 0.129*grazing);
	ROUGHNESS = 0.74;
	SPECULAR = 0.19;
}
