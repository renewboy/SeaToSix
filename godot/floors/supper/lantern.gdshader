shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 silk;
uniform float flame;
uniform float pulse;
varying vec3 p;
varying vec3 view;

void vertex(){
	p=VERTEX;
	view=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz-p;
}

void fragment(){
	vec2 uv=vec2(atan(p.z,p.x)/6.283185,p.y*9.);
	float fibre=texture(field,uv*vec2(2.5,1.35)).r;
	float paper=texture(field,uv*5.).r;
	float rib=pow(max(.0,cos(uv.y*85.)),5.);
	float seam=pow(max(.0,cos(uv.x*75.4)),17.);
	float woven=.78+.20*fibre+.18*paper-.27*rib-.17*seam;
	float shade=abs(dot(normalize(view),normalize(p)));
	float light=exp(-abs(p.y)*22.)*(.37+.67*shade);
	vec3 wall=mix(silk*.45+vec3(.083,.107,.153),silk,flame);
	vec3 colour=wall*(.5+.31*shade+.21*flame)*woven;
	colour+=mix(silk,vec3(1.,.906,.65),.75)*light*(.09+.58*flame+.29*pulse);
	float curve=cos(uv.x*56.55);
	float sea=abs(uv.y+.177-.038*curve);
	float crest=1.-smoothstep(.006,.021,sea);
	crest+=1.-smoothstep(.006,.021,abs(sea-.037));
	vec2 wake=vec2(fract(uv.x*4.)-.5,uv.y-.062);
	float gull=1.-smoothstep(.004,.019,abs(wake.y-.326*abs(wake.x)+wake.x*wake.x*.94));
	crest=max(crest,gull*(1.-smoothstep(.13,.19,abs(wake.x))));
	colour=mix(colour,vec3(1.,.73,.31)*(.41+.44*flame),clamp(.8*crest,0.,1.));
	float trim=smoothstep(.035,.036,abs(p.y));
	colour=mix(colour,vec3(.97,.68,.36)*(.38+.51*flame),trim);
	ALBEDO=OUTPUT_IS_SRGB?colour:pow(colour,vec3(2.2));
}
