shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
uniform sampler2D ripples : repeat_enable,filter_linear_mipmap;
uniform vec3 sky; // light, time, wind

void vertex() {
	float u=UV.x;
	float v=UV.y-.5;
	float arch=sin(PI*u);
	float r=1.+.108*v;
	VERTEX.x=r*5.65*cos(PI*u)+.31*sky.z*arch;
	VERTEX.y=r*3.37*arch+.243*v+.053*sin(3.4*sky.y+u*7.);
	VERTEX.z=arch*.34+.15*v;
}

void fragment() {
	vec2 q=UV;
	float grain=texture(ripples,q*vec2(1.27,.19)+vec2(.022,-.018)*sky.y).b;
	float v=q.y+.048*(grain-.5);
	float hue=smoothstep(.06,.94,v);
	vec3 prism=mix(vec3(.57,.31,.96),vec3(.22,.61,1.),smoothstep(.0,.33,hue));
	prism=mix(prism,vec3(.26,.96,.68),smoothstep(.22,.49,hue));
	prism=mix(prism,vec3(1.,.85,.24),smoothstep(.42,.72,hue));
	prism=mix(prism,vec3(1.,.22,.14),smoothstep(.68,1.,hue));
	float band=smoothstep(.12,.34,v)*(1.-smoothstep(.68,.91,v));
	float ends=smoothstep(.0,.22,q.x)*(1.-smoothstep(.78,1.,q.x));
	float ray=pow(max(.0,cos(38.*q.x+1.7*sky.y)),8.);
	ALBEDO=prism+vec3(.12,.13,.09)+ray*.07;
	ALPHA=sky.x*ends*(.63*band+.11*(1.-abs(v-.5)*2.))*(.56+.64*grain);
}
