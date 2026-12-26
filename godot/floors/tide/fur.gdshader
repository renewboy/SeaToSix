shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform vec3 motion;
varying vec3 p;
varying vec3 part;
varying float zone;

void vertex() {
	p=VERTEX;
	part = vec3(UV2,UV.x);
	zone = UV2.x;
	if (zone==3.) {
		float w = smoothstep(.54,1.,UV.x);
		float beat = motion.x*2.11+UV.x*2.;
		VERTEX.y += w*(.031+.043*sin(beat)+.043*motion.y);
		VERTEX.z += w*.051*sin(beat*1.12);
	}
}

float fleck(vec2 q){
	vec3 h = fract(q.xyx*vec3(.1031,.103,.0973));
	h += dot(h,h.yxz+33.33);
	return fract((h.x+h.y)*h.z);
}
float stroke(vec2 q) {
	vec2 k=floor(q);
	vec2 v=smoothstep(vec2(0.),vec2(1.),fract(q));
	return mix(mix(fleck(k),fleck(k+vec2(1.,0.)),v.x),
			   mix(fleck(k+vec2(0.,1.)),fleck(k+1.),v.x),v.y);
}
float mark(float x,float width) {
	return 1.-smoothstep(.21*width,width,abs(x));
}

void fragment(){
	vec2 flow = zone==1. ? vec2(p.x-.27*p.y*sign(p.x),p.y+.23*p.z) : vec2(p.x+p.y*.31,p.y+p.z*.43);
	float wash = stroke(flow*vec2(201.,81.))-.5;
	float hair = stroke(flow*vec2(875.,184.) + .6*wash)-.5;
	float arc = .0014*hair+.0027*wash;
	vec3 color=COLOR.rgb;
	vec3 cream=vec3(.991,.887,.686);
	vec3 rust=vec3(.667,.273,.078);
	float white=0., band=0.;
	float x=abs(p.x);
	if (zone==1.) {
		float stripe = .041 + .13*p.y;
		float brow=mark(x+.31*max(.056-p.y,0.)+arc,.017)*smoothstep(.027,.144,p.y);
		float crown = mark(x-stripe+arc,.019)*smoothstep(.069,.142,p.y);
		float temple = mark(x-.113-.199*p.y+arc,.016)*smoothstep(.05,.12,p.y);
		float cheeks = max(mark(p.y+.013-.144*x+arc,.016),
			mark(p.y+.074-.207*x+arc,.015))*smoothstep(.139,.203,x);
		band = max(max(brow,crown),max(temple,cheeks));
		float bib= .074+arc-.50*pow(max(0.,x-.038)*5.,2.);
		white=smoothstep(-.008,.008,bib-(p.y+.111))*smoothstep(.026,.132,p.z);
		white=max(white,mark(x+arc,.044)*(1.-smoothstep(-.046,.022,p.y))*smoothstep(.10,.16,p.z));
		white += .267*mark(p.y-.072-.17*x,.029)*mark(x-.087,.069);
		color += vec3(.047,.051,.033)*smoothstep(.0,.16,p.z);
	} else if(zone==2.) {
		float d = p.x+.052*cos(p.y*9.+.27)+arc;
		float stripes=pow(.5+.5*cos(d*69.+1.21*sin(d*13.)),2.51);
		band=stripes*smoothstep(.094,.295,p.y);
		white=.40*(1.-smoothstep(.064,.122,p.y));
	} else if(zone==3.) {
		band = smoothstep(.31,.65,sin(part.z*29.2+arc*116.));
		white=smoothstep(.837,.903,part.z);
	} else if(zone==7.) {
		band=.67*mark(p.x-.067+arc,.036);
		white=smoothstep(.14,.222,p.x+arc);
	}
	color = mix(color,rust,band*.734);
	color = mix(color,cream,clamp(white,0.,1.));
	float edge=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),2.14);
	color *= .984+.113*hair+.072*wash;
	if(zone==6.) color*=.89;
	ALBEDO=color*.874;
	EMISSION=color*(.096+.197*edge)+vec3(.071,.027,.014)*edge;
	EMISSION+=vec3(.462,.302,.077)*motion.z*(.06+.66*float(zone==4.||zone==6.));
	ROUGHNESS=.938;
}
