shader_type canvas_item;
render_mode unshaded;
uniform vec4 current;
uniform vec2 energy;
void fragment(){
	vec2 d=(UV-.5)*236.;
	vec2 p=vec2(dot(d,current.xy),dot(d,vec2(-current.y,current.x)));
	float strength=current.z;
	float release=current.w;
	float t=energy.x;
	float w=12.+21.*strength+6.*energy.y;
	float r=length(d);
	float phase=atan(p.y,p.x+.001);
	float wobble=1.6*sin(phase*4.+2.3*t)+.67*sin(11.*phase+t);
	float edge=r-w-wobble-release*58.;
	float lace=pow(max(0.,.54+.46*cos(phase*5.-t*3.1)),2.);
	float front=smoothstep(-.6,.85,p.x/max(1.,r));
	float rim=exp(-abs(edge)*.98)*(.26+.68*front);
	float white=exp(-abs(edge-4.)*.61)*lace*.7;
	float core=exp(-abs(edge)*.16)*front;
	float flecks=0.;
	for(int i=0;i<7;i++){
		float k=float(i);
		float run=fract(t*1.63+k*.279);
		vec2 drop=p+vec2(14.+run*(23.+k*9.),sin(k*12.2+1.35*run)*(w+run*11.));
		flecks+=(1.-smoothstep(.51,2.3,length(drop)))*sin(run*PI);
	}
	float alpha=(.6*rim+.35*white+.18*core+.68*flecks)*(1.-smoothstep(.24,.97,release))*smoothstep(.0,.15,t);
	COLOR=vec4(mix(vec3(.21,.81,.89),vec3(1.,.98,.76),clamp(.24+rim+flecks,0.,1.)),alpha);
}
