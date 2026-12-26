shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 weather;
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	float row=UV.y;
	float spread=sin(UV.x*PI);
	float gust=sin(2.1*weather.x+weather.y+2.42*UV.x-row*4.85);
	float catch_wind=weather.z;
	float turn=weather.w;
	float rocker=sin(PI*row);
	VERTEX.y+=row*row*(.024*gust+.16*catch_wind+.334*turn)+spread*rocker*(.13*catch_wind+.086*turn);
	VERTEX.z-=turn*(.17*row-.048*rocker);
	VERTEX.x+=.032*turn*row*gust;
}
void fragment(){
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL = n*sign(dot(n,VIEW));
	float yarn=texture(fabric,UV*vec2(2.45,2.11)).r;
	float panel=fract(UV.x*3.);
	float stripe=smoothstep(0.,.016,panel)*(1.-smoothstep(.48,.5,panel));
	float piping=smoothstep(.475,.49,abs(panel-.5));
	float edge=smoothstep(.883,.894,UV.y);
	vec3 canvas=mix(vec3(.088,.332,.346),vec3(.731,.847,.751),stripe);
	if (weather.y<.5){
		canvas=mix(vec3(.264,.437,.458),vec3(.283,.483,.470),stripe);
		edge*=.56;
	}
	canvas=mix(canvas,vec3(.943,.666,.36),edge*.74+.14*piping);
	canvas*=.83+.23*yarn+.03*sin(87.*UV.x);
	ALBEDO=canvas;
	ROUGHNESS=.77;
	EMISSION=canvas*.093+vec3(.07,.41,.48)*(weather.z*.51+weather.w*.62)*(.55+.45*edge);
}
