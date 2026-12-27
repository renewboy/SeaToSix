shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform vec3 route[36];
uniform vec3 progress; // elapsed seconds, water, scintillation
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
varying vec3 shade;
varying float fade;
varying float kind;
varying vec2 foam;

vec3 visit(float along){
	float u=clamp(along,.0,.999)*35.;
	int index=int(u);
	return mix(route[index],route[index+1],fract(u));
}

void vertex(){
	kind=UV2.x;
	float age=progress.x;
	float u=UV.x;
	float seed=UV2.y;
	if(kind>.5){
		u=fract(seed*5.1689+age*(.89+.04*cos(seed)));
	}
	vec3 p=visit(u);
	vec3 direction=normalize(visit(u-.021)-visit(u+.021)+vec3(.0001,0.,0.));
	vec3 up=normalize(vec3(-direction.y,direction.x,.001));
	vec3 normal=normalize(cross(direction,up));
	float twist=8.*u-6.3*age+seed;
	float taper=sin(PI*pow(max(.0,u),.66));
	float strength=progress.y;
	vec3 pearl=vec3(.887,1.,.976);
	vec3 gold=vec3(.994,.708,.22);
	vec3 aqua=vec3(.034,.55,.735);
	float lace=.64+.21*sin(19.*u+seed-age*6.)+.15*sin(27.*u+seed+age*4.3);
	if(kind<.5){
		float v=UV.y*2.-1.;
		float width=(.084+.104*strength)*lace;
		float h=(.076+.074*progress.z)*sin(twist);
		p+=up*taper*(v*width+h)+normal*taper*(.175*cos(twist)+.081*v*sin(twist));
		float edge=1.-smoothstep(.0,.157,abs(v-.85));
		float sunlight=.5+.5*sin(seed*2.25+age*.83);
		shade=mix(aqua,mix(pearl,gold,.41*sunlight),edge+.31*UV.y);
		fade=(.61+.31*edge)*taper*strength;
		foam=vec2(4.71*u-age*.84,UV.y*.53+.13*seed);
	} else {
		float a=fract(seed*5.6827);
		float b=fract(seed*1.45258);
		float r=.25+.55*a;
		p+=up*.284*sin(twist)+normal*(.21+.51*b)*sin(twist*1.31);
		p.y+=r*u*(2.71-3.8*u);
		p+=VERTEX*(.009+.023*pow(a,2.))*(.81+.31*sin(twist));
		shade=mix(pearl,gold,b)*(.92+.41*abs(NORMAL.z));
		fade=taper*strength*(.66+.34*b);
		foam=vec2(0.);
	}
	VERTEX=p;
}

void fragment(){
	vec3 col=shade;
	float opacity=fade;
	if(kind<.5){
		float flow=texture(cloud,foam).g;
		float crest=smoothstep(.73,.94,flow+UV.y*.37);
		col+=vec3(.26,.35,.28)*crest;
		opacity*=.82+.18*flow;
	}
	if(opacity<.005) discard;
	ALBEDO=col;
	ALPHA=opacity;
}
