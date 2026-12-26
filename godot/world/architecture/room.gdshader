shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying vec2 lamp;
void vertex() {
	lamp = UV2;
}

void fragment() {
	vec3 pigment = COLOR.rgb;
	float phase = mix(UV.y*14.0, UV.x*24.0, lamp.x);
	float width = max(fwidth(phase), 0.002);
	float rib = (1.0-smoothstep(0.,0.065+0.56*width,abs(fract(phase)-0.5))) / (1.0+width*5.0);
	float halo = sin(PI*UV.y);
	vec3 shade = pigment*(0.67+0.36*halo)*(1.0-0.51*mix(1.0,0.45,lamp.x)*rib);
	ALBEDO = pigment * mix(0.69,0.11,lamp.y);
	EMISSION = mix(pigment * vec3(0.164,0.071,0.031), shade, lamp.y);
}
