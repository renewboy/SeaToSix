shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, blend_mix, depth_draw_never;

uniform sampler2D haze : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D speck : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float age = 40.;
uniform float light = 0.;
uniform vec3 contact;
uniform float invitation;
uniform float inside;
varying vec3 site;

void vertex() {
	site = VERTEX;
}

void fragment() {
	vec2 p = site.xy;
	float mist = texture(haze,p*.73).r;
	float salt = texture(speck,p*vec2(2.4,.39)).r;
	float d = length(p-contact.xy);
	float wave = exp(-abs(d-1.61*age)*19.);
	float ring = sin(57.*d-96.*age)*exp(-age*3.2);
	vec2 uv = UV + .006*vec2(salt-.5,mist-.5) + ring*.003;
	float bevel = min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
	float bead = exp(-bevel*64.);
	vec3 reflected = reflect(-VIEW,normalize(NORMAL));
	float slope = uv.x+.44*uv.y-.082*reflected.x;
	float shine = smoothstep(.514,.525,slope)*(1.-smoothstep(.643,.66,slope))
		+.61*smoothstep(.677,.692,slope)*(1.-smoothstep(.705,.717,slope));
	float dusk = smoothstep(.34,.84,uv.y);
	float fog = smoothstep(.38,.65,salt*.78+mist*.22);
	vec3 glass = mix(vec3(.076,.258,.368),vec3(.421,.684,.744),dusk);
	glass *= .7+.41*mist+.17*fog;
	glass += vec3(.38,.622,.748)*(.43*shine+bead*.47);
	glass += vec3(.59,.72,.76)*pow(max(0.,1.-dot(NORMAL,VIEW)),3.);
	glass *= .063+.72*light+.38*invitation;
	glass += vec3(.53,.92,1.)*(.63*wave+.14*ring+.48*exp(-age*2.9));
	ALBEDO = OUTPUT_IS_SRGB ? glass : pow(max(glass,vec3(.0)),vec3(2.2));
	float clearing = smoothstep(.08,.76,inside-.12*salt+.05*mist);
	ALPHA = mix(.83+.12*fog,.082+.14*shine+.38*bead,clearing);
}
