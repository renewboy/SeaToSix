shader_type spatial;
render_mode cull_disabled;
uniform sampler2D thread : source_color, repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 q;
void vertex() {
	q=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment() {
	vec2 at = vec2(q.x+q.z*.59,q.y-.22*q.z);
	vec2 p = at*vec2(15.,17.);
	p.x+=.5*floor(p.y);
	vec2 seed = floor(p);
	vec2 d=fract(p)-.5;
	float phi=atan(d.y,d.x+.0001)+sin(dot(seed,vec2(1.,2.)));
	float r=length(d);
	float a=clamp(fwidth(r),.013,.18);
	float bloom = 1.-smoothstep(.186-a,.186+a,r-.056*cos(5.*phi));
	float heart = 1.-smoothstep(.049-a,.049+a,r);
	float light = texture(thread,at*3.).r;
	vec3 calico = mix(vec3(.155,.274,.356),vec3(.29,.423,.472),.48+.4*sin(at.x*43.+at.y*6.));
	vec3 dye = mix(vec3(.92,.72,.529),vec3(.711,.814,.76),.5+.5*cos(seed.y+seed.x*31.));
	ALBEDO=mix(mix(calico,dye,bloom*.83),vec3(.826,.503,.218),heart)*(.71+.55*light);
	EMISSION=ALBEDO*.094;
	ROUGHNESS=.87;
}
