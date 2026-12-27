shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float phase;
uniform float aspect;
varying vec3 sheet;
varying vec2 stitch_uv;

void vertex() {
	float t=phase;
	float x=UV.x;
	float y=UV.y;
	float angle=x*14.+t*4.7-y*.87;
	float ripple=sin(angle+1.2*sin(y*4.1+t*3.))+sin(3.2*angle)*.22;
	float pull=sin(PI*t);
	float travel=-1.82+3.64*smoothstep(.01,.99,t);
	float bias=(x-.5)*.67;
	float bow=.205*sin(PI*x+2.3*t-.5)+ripple*.032;
	vec3 q=vec3((x-.5)*1.61*aspect,(.5-y)*1.78+travel+bias+bow,-1.075);
	q.x+=pull*(.117*cos(2.*PI*y+t*5.)+.11*sin(t*5.));
	q.z+=pull*(.066*ripple+.11*cos(6.*y+3.*x-6.3*t)+.023*sin(22.*x+11.*y-4.*t));
	sheet=q;
	stitch_uv=vec2((x-.5)*aspect*.91+.5,y);
	VERTEX=q;
}

float line(float x,float width) {
	return 1.-smoothstep(width,width+.00125,abs(x));
}

void fragment(){
	vec3 n=normalize(cross(dFdx(sheet),dFdy(sheet)));
	if(n.z<0.) n=-n;
	vec2 p=stitch_uv;
	float sun=dot(n,normalize(vec3(-.56,.55,.72)));
	float fibre=texture(weave,p*3.7).r;
	vec3 cloth=mix(vec3(.43,.692,.69),vec3(1.,.914,.751),smoothstep(-.58,.95,sun));
	float caustic=sin(p.x*18.+1.72*sin(p.y*11.+phase*4.))+.76*sin(p.y*24.+phase*6.);
	cloth+=vec3(.19,.16,.098)*exp(-6.*caustic*caustic)*smoothstep(.21,.71,p.y);
	float hem=min(p.y,1.-p.y);
	float stripe=line(hem-.079,.009)+line(hem-.060,.0026);
	cloth=mix(cloth,vec3(.135,.494,.558),.81*stripe);
	cloth*=1.-.16*(1.-smoothstep(.011,.018,hem));
	cloth=mix(cloth,vec3(.226,.517,.546),.63*line(hem-.022,.0009)*smoothstep(-.5,.3,cos(p.x*760.)));
	for(int i=0;i<3;i++){
		float k=float(i);
		vec2 pos=vec2(.622-.124*k,.466+.056*k-.085*sin(k*PI*.5));
		vec2 q=(p-pos)*(i==2 ? 14.5 : 11.2);
		q.y+=q.x*(.03+.11*k);
		float body=length(q*vec2(.76,1.7))-.275;
		float tail=max(abs(q.y-.054*float(i==2))+.95*(q.x+.287),-.542-q.x);
		vec3 color=i==2?vec3(.838,.218,.134):vec3(.09,.384,.482);
		float stitch=smoothstep(-.65,.5,sin(213.*(q.y-.55*q.x)));
		float shape=min(body,tail);
		cloth=mix(cloth,color*(.78+.28*stitch),.91*(1.-smoothstep(-.018,.018,shape)));
		cloth=mix(cloth,vec3(1.,.803,.428),1.-smoothstep(.017,.036,length(q-vec2(.227,-.045))));
	}
	cloth*=.82+.2*fibre+.082*sun;
	ALBEDO=cloth;
}
