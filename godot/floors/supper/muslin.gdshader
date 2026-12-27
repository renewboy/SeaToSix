shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float clock;
uniform float night;
varying float angle;
void vertex() {
	float gust = sin(clock*1.27-2.5*UV.y+1.4*UV.x);
	VERTEX.z += UV.y*(.017*gust+.01);
	VERTEX.x += .015*UV.y*sin(clock*.83+VERTEX.z);
	VERTEX.y += .018*UV.y*UV.y*(gust+.42*sin(UV.x*24.));
	angle = NORMAL.x;
}
void fragment(){
	float hem = smoothstep(.928,.934,UV.y)-smoothstep(.975,.985,UV.y);
	float warp = 1.-smoothstep(.036,.22,abs(fract(UV.x*130.)-.5));
	float cast = .72+.18*angle+.085*sin(UV.x*32.+UV.y*1.33);
	ALBEDO = mix(vec3(.86,.81,.78),vec3(1.,.872,.696),cast) * cast + vec3(.21,.11,.08);
	ALBEDO*=mix(vec3(1.),vec3(.47,.77,1.06),night);
	ALPHA = .56+.23*angle+.26*hem+.122*warp;
}
