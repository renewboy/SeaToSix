shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex() {
	world=VERTEX;
}
void fragment(){
	vec3 p=world;
	float hair=sin(p.y*761.+2.34*sin(p.x*217.)+p.z*102.)*sin(p.z*280.-p.x*78.);
	float tiger=sin(15.*p.x+1.8*sin(2.73*p.y+p.z*2.8));
	float marks=smoothstep(.72,.847,tiger)*(1.-smoothstep(.92,1.,-p.y));
	vec3 color=COLOR.rgb;
	if(color.r>color.g*1.25) {
		color=mix(color,vec3(.702,.303,.087),.63*marks);
	}
	float edge=1.-abs(dot(NORMAL,VIEW));
	color*=.97+.047*hair;
	ALBEDO=color;
	EMISSION=color*(.077+.24*edge*edge);
	ROUGHNESS=.91;
}
