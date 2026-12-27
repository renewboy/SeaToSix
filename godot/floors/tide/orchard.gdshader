shader_type spatial;
render_mode cull_disabled;
uniform bool fruit;
uniform float return_x = 8.;
uniform vec3 swell;
uniform vec3 current = vec3(0.); // concert, crest x, circulation
uniform sampler2D chop : repeat_enable, filter_linear_mipmap;
varying vec2 flow;
varying vec3 point;
varying float seed;
varying float wet;
varying float heave;

// The spill and every floated orange share the same waterline and travelling wave.
float waterline(vec2 p) {
	float t=swell.x;
	float wake=.0;
	if(current.x>0.){
		float d=p.x-current.y+.31*sin(4.*p.y-2.3*t);
		wake=(.057+.108*swell.z)*exp(-d*d*2.7)+.036*sin(4.7*p.y+t*3.26+p.x*2.1);
	}
	return .082+wake+(.068+.044*swell.z)*(.56+.34*sin(p.x*7.7+p.y*3.2-4.85*t)
		  +.17*sin(12.1*p.y-5.4*p.x+4.69*t));
}

// The same meandering channel carries the water mesh and every orange.
vec2 channel(float x) {
	float t=swell.x;
	float bend=.169*sin(1.91*x-.92*t)+.067*cos(2.36*x+t*1.74);
	float width=.56+.103*sin(3.12*x-1.76*t)+.054*cos(5.3*x+t)+.062*swell.z;
	return vec2(2.448+bend,width);
}

vec2 basin() {
	float radius=1.57+.98*smoothstep(.0,.97,swell.y);
	return vec2(-3.186+radius,radius);
}

float bank(vec2 p){
	vec2 along=basin();
	vec2 across=channel(p.x);
	float outer=length(vec2((p.x-along.x)/along.y,(p.y-across.x)/across.y));
	return .72*(1.-outer)+.024*sin(7.17*p.y+2.36*swell.x+4.2*p.x);
}

vec2 orbit(float id,float key) {
	// Faster through the ends of each turn. Small rafts gather in the
	// bends and then fan out as the crest passes underneath.
	float lane=id<28. ? 0. : (id<46. ? 1. : 2.);
	float u=lane<.5 ? id/28. : (lane<1.5 ? (id-28.)/18. : (id-46.)/8.);
	float t=swell.x;
	float phase=TAU*u+lane*1.41+current.z*(.486+.088*lane);
	float angle=phase+.228*sin(2.*phase)+.082*sin(3.*phase+.57*t)+.061*(key-.5);
	float r=.773-.253*lane+.048*sin(4.*angle-t)+.076*(key-.5);
	vec2 along=basin();
	float x=along.x+along.y*r*cos(angle);
	vec2 across=channel(x);
	return vec2(x,across.x+across.y*r*sin(angle));
}

float advance(vec2 p){
	float front=p.x+.21*pow(abs(p.y-2.52),1.79)+.094*sin(p.y*7.4+p.x*2.78);
	if(return_x<7.){
		float bow=front-return_x;
		return smoothstep(-.29,.19,bow)*(1.-smoothstep(.89,2.36,bow))*swell.y;
	}
	return smoothstep(-.19,.37,5.85*swell.y-3.33-front);
}

void vertex(){
	vec2 p=fruit ? MODEL_MATRIX[3].xz : (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	seed=fruit ? INSTANCE_CUSTOM.r : 0.;
	wet=advance(p);
	if(current.x>0.) {
		wet=smoothstep(.0,.33,swell.y);
		if(fruit){
			p=orbit(float(INSTANCE_ID),seed);
		}
	}
	heave=waterline(p);
	flow=p;
	if (fruit){
		float roll=.39*sin(swell.x*2.5+seed*28.)+.49*cos(swell.x*1.1+17.*seed);
		mat2 turn=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)));
		vec3 offset=vec3(0.);
		if(current.x>0.){
			mat3 axes=mat3(MODEL_MATRIX);
			vec2 shift=p-MODEL_MATRIX[3].xz;
			offset=transpose(axes)*vec3(shift.x,0.,shift.y)/dot(axes[0],axes[0]);
		}
		VERTEX.xy=turn*VERTEX.xy;
		NORMAL.xy=turn*NORMAL.xy;
		VERTEX*=max(.001,wet);
		VERTEX+=offset;
		VERTEX.y+=(heave+.031)*wet/max(length(MODEL_MATRIX[1].xyz),.001);
	} else {
		float px=abs((p.x+.566)/2.46);
		float ribbon=.90-.265*px*px*px+.051*sin(p.x*5.4);
		float lip=ribbon-abs(p.y-2.451-.11*sin(2.45*p.x));
		if(current.x>0.) lip=bank(p);
		VERTEX.y+=wet*heave*smoothstep(-.054,.135,lip);
	}
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	if(wet<.012) discard;
	if(fruit){
		vec3 rind=mix(vec3(.92,.19,.012),vec3(1.,.51,.041),seed);
		float grit=fract(sin(dot(floor(point*540.),vec3(5.93,8.37,3.73)))*356.395);
		vec3 c=UV2.x>9.5 || UV2.x<8.5 ? vec3(.214,.417,.093) : rind;
		float dipped=point.y-heave;
		float flash=1.-smoothstep(.003,.009,abs(dipped-.004));
		ALBEDO=c*(.87+grit*.11)+.61*flash;
		EMISSION=vec3(.16,.042,.006)*c+.26*flash;
		ROUGHNESS=.37+.19*grit;
	} else {
		vec2 rim=min(UV,vec2(1.)-UV);
		vec3 rip=texture(chop,flow*.32+swell.x*vec2(-.087,.049)).rgb;
		float px=abs((flow.x+.566)/2.46);
		float ribbon=.918-.265*px*px*px+.051*sin(flow.x*5.4);
		float lip=ribbon-abs(flow.y-2.451-.11*sin(2.45*flow.x));
		float edge=min(rim.x*5.3-.051,lip);
		if(current.x>0.) edge=bank(flow)+.035;
		float curls=cos(31.*flow.y-12.*flow.x+7.3*rip.r+7.*heave);
		float border=edge-.057*rip.b-.036*curls-.026*sin(9.*flow.x+5.*flow.y);
		if(border<0.) discard;
		float froth=pow(.5+.5*curls,11.)*.67+(1.-smoothstep(.0,.041,border));
		froth+=.92*(1.-smoothstep(.42,.97,wet));
		vec3 tint=mix(vec3(.022,.243,.361),vec3(.099,.547,.61),.45*rip.b+heave*3.);
		if(current.x>0.){
			float striation=.5+.5*cos(18.*flow.y+rip.b*6.+swell.x*3.1-2.87*flow.x);
			froth*=.36+.54*(1.-smoothstep(.04,.22,border));
			tint=mix(vec3(.008,.17,.294),vec3(.049,.527,.546),clamp(.12+.29*rip.r+.071*striation+1.9*heave,.0,1.));
		}
		ALBEDO=tint;
		EMISSION=tint*.54+vec3(.872,.964,.94)*froth;
		ROUGHNESS=.29;
	}
}
