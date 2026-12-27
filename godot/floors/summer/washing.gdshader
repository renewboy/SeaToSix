shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cotton : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float gust;
uniform bool fish;
uniform float escape;
varying float fold;
void vertex() {
	float a = UV.x*16.5+UV2.x+UV.y;
	float breeze = 1.17*clock+UV2.x*1.64+UV2.y-UV.y*2.8;
	fold = sin(a+.53*sin(breeze));
	VERTEX.z += UV.y*UV.y*(.091+.119*sin(breeze)+.053*fold);
	VERTEX.y += UV.y*UV.y*(.03+.029*sin(breeze)+.017*fold);
	VERTEX.y += gust*UV.y*UV.y*(.6+.25*sin(PI*UV.x));
	VERTEX.z += gust*UV.y*(.72+.1*sin(13.*UV.x));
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
	if (fish) {
		for(int i=0;i<3;i++){
			vec2 p=(UV-vec2(.32+.165*float(i),.44-.061*sin(float(i)*2.)))*vec2(14.,12.);
			float head=length(p*vec2(1.35,2.89));
			float tail=max(abs(p.y+.12*float(i==0))+.76*(p.x+.41),-.92-p.x);
			float body=1.-smoothstep(.0,.056,min(head-1.,tail));
			float kept=i==0 ? 1.-escape : 1.;
			vec3 ink=i==0 ? vec3(.78,.124,.029) : vec3(.062,.31,.39);
			dye=mix(dye,ink,body*kept);
			dye=mix(dye,vec3(1.,.89,.53),kept*(1.-smoothstep(.05,.08,length(p-vec2(.38,-.051)))));
		}
	}
	ALBEDO = dye*(.89+.15*fold+.21*(texture(cotton,UV*2.).r-.5)-.16*hem);
	EMISSION = ALBEDO*.21;
	ROUGHNESS = .87;
}
