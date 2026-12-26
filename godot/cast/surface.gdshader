shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float weight;
uniform bool leap;
uniform float stage_height;

void fragment() {
	vec4 whale=texture(TEXTURE,UV);
	float y=(SCREEN_UV.y-.5)*stage_height+450.0;
	float open_air = 1.0-smoothstep(226.0,341.0,y);
	float deep_water = smoothstep(366.0,571.0,y);
	vec3 light = leap ? vec3(1.08,1.11,1.08) : vec3(.71,1.07,1.11);
	vec3 sheen = leap ? vec3(.072,.124,.108) : vec3(.012,.147,.181);
	float edge = leap ? open_air : deep_water;
	vec3 pigment=whale.rgb*light+sheen*whale.a;
	COLOR=vec4(pigment,whale.a)*weight*edge;
}
