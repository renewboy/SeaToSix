shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float clock;
uniform float depth;
uniform float tilt;
uniform float basin;
uniform vec4 caustics;
uniform vec2 focus;
uniform vec2 bow;
uniform float launch;
uniform sampler2D waves : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 world;

void vertex(){
	vec2 q=UV;
	float tide=.54*sin(14.8*q.y+7.*q.x-clock*3.1)+.33*sin(21.*q.x-1.2*clock+5.5*q.y);
	float swell=sin(length(q-bow)*36.-clock*3.8)*exp(-2.3*length(q-bow));
	VERTEX.y+=(.00034+.0016*depth)*(tide+.47*swell*launch)*(1.-smoothstep(.72,1.,length(q)));
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float bell(float x){return exp(-x*x);}
void fragment(){
	vec2 q=UV;
	float r=length(q);
	vec2 drift=clock*vec2(-.013,.035);
	vec4 broad=texture(waves,q*vec2(.394,.43)+drift)-.5;
	vec4 chop=texture(waves,q*vec2(.86,1.36)-drift*.77+.065*broad.rg)-.5;
	vec4 cap=texture(waves,q*vec2(2.,2.7)-drift*1.2+.094*chop.rg)-.5;
	vec2 tilt_field=broad.rg+chop.rg*.49+cap.rg*.19;
	float wake=length((q-bow)*vec2(.81,1.0));
	float circle=sin(wake*39.-3.94*clock+2.1*broad.b)*exp(-wake*3.3);
	tilt_field+=vec2(0.,circle*.292*launch);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 n=normalize(vec3(tilt_field.x*(.11+.21*depth),1.,tilt_field.y*(.17+.31*depth)));
	vec3 ray=reflect(-eye,n);
	vec3 gold=vec3(1.,.733,.339);
	float crest=clamp(.5+broad.b+chop.b*.58+cap.a*.22,0.,1.);
	vec3 sea=mix(vec3(.066,.259,.395),vec3(.175,.655,.722),crest);
	sea+=.075*chop.a+.104*cap.b;
	float horizon=q.y+.33+.095*tilt_field.y;
	vec3 sky=mix(vec3(.994,.743,.445),vec3(.42,.54,.736),smoothstep(0.,.45,-horizon));
	sea=mix(sea,sky,1.-smoothstep(-.056,.025,horizon));
	float window=bell(34.*(ray.x+.39))+bell(48.*(ray.x-.13))+bell(20.*(ray.y-.517));
	vec3 amber=mix(vec3(.465,.182,.031),vec3(.882,.482,.131),.48+.35*crest+.075*q.y);
	vec3 soup=mix(amber,vec3(.314,.555,.603),basin);
	soup=mix(soup,sky,.21*(.44+.56*ray.y))*(1.-.27*window);
	vec3 result=mix(soup,sea,depth);
	float sun_x=q.x-focus.x+.38*tilt_field.x;
	float sun_y=q.y-focus.y+.087*tilt_field.y;
	float path=bell(4.9*sun_x);
	float spark=smoothstep(.626,.915,crest+.42*chop.a);
	float disc=1.-smoothstep(.122,.152,length(vec2(sun_x,sun_y)));
	float scatter=exp(-5.1*length(vec2(sun_x,sun_y)));
	result+=gold*(disc*.78+scatter*.56+path*(.17+spark*1.55))*tilt;
	result+=vec3(.912,.846,.596)*spark*(.09+.24*depth);
	// Reflections are broken up by the actual waves underneath the hull.
	vec2 mirror=q-bow;
	mirror.x+=.139*tilt_field.x;
	mirror.y+=.057*tilt_field.y;
	float sail=1.-smoothstep(.01,.061,abs(mirror.x)-.275+.38*mirror.y);
	sail*=smoothstep(.01,.15,mirror.y)*(1.-smoothstep(.52,.71,mirror.y));
	vec3 flax=mix(vec3(.99,.858,.658),vec3(.94,.314,.123),bell(31.*(mirror.y-.244)));
	result=mix(result,flax,sail*launch*.45);
	result*=1.-launch*.73*bell(7.8*length((q-bow)*vec2(.39,1.)));
	result+=vec3(.61,.88,.915)*launch*max(0.,circle)*.47;
	result *= 1.-.37*smoothstep(.767,.995,r);
	result += gold*exp(-abs(r-.988)*192.)*(.46+.27*crest);
	if(caustics.w>.0){
		vec2 center = q-vec2(-.101,.04);
		float theta = (atan(center.y,center.x)+PI)*3./TAU;
		float lock = theta<1.?caustics.x:theta<2.?caustics.y:caustics.z;
		float sigil = 1.-smoothstep(.012,.034,abs(length(center)-.239));
		float arc = smoothstep(.015,.044,fract(theta))*(1.-smoothstep(.955,.984,fract(theta)));
		result *= 1.-.43*caustics.w;
		result += arc*sigil*mix(vec3(.31,.54,.62),vec3(1.,.69,.23),lock)*caustics.w*(.53+.41*lock);
	}
	ALBEDO=result;
}
