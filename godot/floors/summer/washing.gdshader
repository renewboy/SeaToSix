shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cotton : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float clock;
varying float fold;
void vertex() {
	float a = UV.x*16.5+UV2.x+UV.y;
	float breeze = 1.17*clock+UV2.x*1.64+UV2.y-UV.y*2.8;
	fold = sin(a+.53*sin(breeze));
	VERTEX.z += UV.y*UV.y*(.091+.119*sin(breeze)+.053*fold);
	VERTEX.y += UV.y*UV.y*(.03+.029*sin(breeze)+.017*fold);
	NORMAL = normalize(vec3(-.37*UV.y*cos(a),.13,.95));
}
void fragment() {
	vec3 dye=COLOR.rgb;
	float edge = abs(UV.x-.5);
	float stripe = 1.-smoothstep(.012,.02,abs(UV.y-.846));
	stripe += 1.-smoothstep(.004,.012,abs(UV.y-.785));
	if (UV2.x < .5) {
		dye=mix(dye,vec3(.11,.44,.55),.72*stripe);
	} else if (UV2.x < 1.5) {
		dye=mix(dye,vec3(1.,.83,.66),.81*smoothstep(.35,.62,cos(55.*UV.y)));
	} else {
		dye=mix(dye,vec3(.98,.87,.59),.73*stripe);
	}
	float hem = max(smoothstep(.482,.49,edge),smoothstep(.97,.98,UV.y));
	ALBEDO = dye*(.89+.15*fold+.21*(texture(cotton,UV*2.).r-.5)-.16*hem);
	EMISSION = ALBEDO*.21;
	ROUGHNESS = .87;
}
