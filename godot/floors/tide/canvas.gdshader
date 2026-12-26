shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D thread:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 weather;
varying vec3 rest;

void vertex(){
	rest=VERTEX;
	float x=UV.x;
	float row=UV.y;
	float gust=sin(2.1*weather.x+weather.y+3.82*x-row*4.85);
	float cloth=step(.5,weather.y);
	float lift=sin(PI*min(1.,row*1.167));
	float lip=smoothstep(.865,1.,row);
	VERTEX.y+=sin(PI*x)*lift*(.13*weather.w-.03+.021*gust*cloth);
	VERTEX.z+=lip*cloth*(.034*gust+.019*sin(x*17.+weather.x*2.));
}
void fragment(){
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	vec2 at=UV*vec2(1.46,1.83);
	float yarn=texture(fabric,at).r;
	vec2 weave=texture(thread,at).xy-.5;
	NORMAL=normalize(n*sign(dot(n,VIEW))+vec3(weave,0.)*.19);
	float panel=fract(UV.x*4.);
	float aa=clamp(fwidth(panel)*.86,.008,.068);
	float stripe=smoothstep(0.,aa,panel)*(1.-smoothstep(.48,.5+aa,panel));
	float tape=1.-smoothstep(.017,.045,min(UV.x,1.-UV.x));
	float edge=smoothstep(.87,.89,UV.y);
	float hem=1.-smoothstep(.006,.014,abs(UV.y-.939));
	float crease=sin(PI*UV.y)*cos(14.*UV.x);
	vec3 tint=weather.y<1.5 ? vec3(.137,.377,.343) : vec3(.215,.435,.487);
	vec3 canvas=mix(tint,vec3(.886,.837,.693),.79*stripe);
	float metal=1.-step(.5,weather.y);
	if(metal>.5){
		canvas=mix(vec3(.28,.474,.47),vec3(.49,.681,.599),.5+.5*crease);
		edge*=.4;
		hem*=.2;
	}
	canvas*=.83+.19*yarn+.03*sin(87.*UV.x)+.052*crease;
	canvas=mix(canvas,vec3(.855,.649,.375),edge*.55+.23*tape+.17*hem);
	canvas+=.06*smoothstep(.73,.94,sin(262.*UV.x))*hem;
	ALBEDO=canvas;
	METALLIC=metal*.27;
	ROUGHNESS=.82-.34*metal;
	float squeeze=weather.z*.47+weather.w*.65;
	float rays=1.-smoothstep(.01,.082,abs(sin(UV.x*15.+weather.x*3.)+.58*cos(UV.y*11.-weather.x*5.)));
	EMISSION=canvas*.085+vec3(.13,.572,.67)*squeeze*(.34+.62*edge+rays*.46);
}
