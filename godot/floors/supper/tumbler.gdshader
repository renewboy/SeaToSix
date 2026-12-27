shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform float clock;
uniform float glint;
uniform float power;
uniform sampler2D salt : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 site;
void vertex(){
	site = VERTEX;
}
void fragment(){
	float h = site.y;
	float f = abs(dot(VIEW,NORMAL));
	float angle = atan(site.z,site.x+.00001);
	float film = texture(salt,vec2(angle*.327,h*2.91)).b;
	float wall = smoothstep(.003,.013,h)*(1.-smoothstep(.139,.144,h));
	float lip = exp(-abs(.142-h)*952.);
	float ray = pow(abs(sin(angle*3.+.71)),42.) + .31*pow(abs(sin(angle*5.)),19.);
	float foot = .41*pow(abs(sin(angle*16.)),9.)*(1.-smoothstep(.022,.076,h));
	float silk = max(0.,.28-film)*.31;
	float pool = 1.-smoothstep(.084,.086,h);
	float ring = exp(-abs(h-.085)*526.) + .47*exp(-abs(h-.015)*622.);
	float bevel = pow(1.-f,3.);
	float scatter = .29*sin(h*420.+angle*7.+clock)*ring;
	vec3 glass = mix(vec3(.32,.68,.78),vec3(.88,.99,.94),.13+bevel+.47*ray);
	vec3 honey = vec3(1.,.57,.12);
	glass += vec3(.48,.41,.29)*(foot+ring+ray)+pool*honey*power*(.49+film+scatter);
	ALBEDO = glass + glint*vec3(1.,.62,.18)*(.41+.52*ray);
	ALPHA = clamp(.049+pool*.081+.47*bevel+.53*lip+foot+.28*ray+silk+.17*(1.-wall)+.31*ring,.0,.94);
}
