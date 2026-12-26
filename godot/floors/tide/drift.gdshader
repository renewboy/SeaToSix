shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float tide;
uniform bool manta;
varying vec3 local;

void vertex(){
	vec3 p=VERTEX;
	if(manta) {
		p.z+=.33*pow(abs(p.x),1.73)*sin(tide-p.y*2.5)+.09*sin(p.y*4.1-tide);
		p.y+=abs(p.x)*.08*cos(tide);
		if(p.y<-.36) p.x+=.12*sin(tide*1.42+p.y*5.)*smoothstep(.38,1.12,-p.y);
	} else {
		float pinch=sin(tide-p.y*5.);
		p.xz*=1.+.086*pinch;
		p.y+=.056*sin(tide)+.017*sin(UV.x*TAU*12.+tide);
		if(p.y<-.05) {
			p.x+=.135*sin(tide*1.4-7.9*p.y+UV.x)*smoothstep(.05,.79,-p.y);
			p.z+=.09*sin(tide+p.y*6.3);
		}
	}
	local=p;
	VERTEX=p;
}
void fragment(){
	vec3 n=normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
	float edge=pow(1.-abs(dot(VIEW,n)),1.43);
	vec3 pearl=vec3(.941,.995,.898);
	float ribbon=pow(.5+.5*cos(UV.x*TAU*12.0+.29*sin(UV.y*6.3)),4.);
	vec3 base=mix(vec3(.046,.489,.614),vec3(.608,.902,.917),UV.y*.6+.29*ribbon);
	if(manta){
		base=mix(vec3(.046,.276,.373),vec3(.31,.794,.809),.48+.37*sin(3.1*local.y+local.x*2.4));
		base+=.132*smoothstep(.75,.96,sin(29.*local.x)*cos(48.*local.y));
		float mark=1.-smoothstep(.011,.025,abs(abs(local.x)-.101)+abs(local.y-.213));
		base=mix(base,vec3(.025,.171,.195),mark);
	}
	ALBEDO=mix(base,pearl,.19+.75*edge)+COLOR.rgb*.191;
	ALPHA=manta?.93:clamp(.42+.35*edge+.23*ribbon+.31*COLOR.r,0.,.975);
}
