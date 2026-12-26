shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float light;
varying vec3 at;
void vertex(){
	at=VERTEX;
}
void fragment(){
	vec3 p = fract(floor(at*1232.)*.1031);
	p += dot(p,p.zyx+31.52);
	float salt=fract((p.x+p.y)*p.z);
	vec3 c=COLOR.rgb;
	float yolk=step(.25,c.r-c.g);
	c=mix(c,vec3(1.,.519,.047),yolk);
	c*=.935+salt*.11;
	ALBEDO=c;
	ROUGHNESS=.33+.29*salt;
	EMISSION=c*(.12+.17*yolk) + vec3(1.,.661,.182)*light*(.45+.62*yolk);
}
