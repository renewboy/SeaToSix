shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cotton : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fish : source_color,filter_linear,repeat_disable;
uniform vec3 near_left;
uniform vec3 near_right;
uniform vec3 far_left;
uniform vec3 far_right;
uniform float high;
uniform float clock;
uniform float fold;
uniform float glow;
uniform float memory;
uniform float departure;

vec3 cloth_at(vec2 uv){
	float t=uv.y;
	float u=uv.x;
	vec3 a=mix(far_left,far_right,u);
	vec3 b=mix(near_left,near_right,u);
	vec3 pt=mix(a,b,t);
	float span=sin(PI*u);
	pt.x+=memory*(u-.5)*.68*sin(PI*t);
	float arch=sin(PI*t);
	float weight=1.-fold;
	float bite = arch*.057 + span*.059;
	// Local pulling wrinkles fan out from each pinched corner.
	vec2 corner = min(uv,1.-uv);
	float angle = atan(corner.y+.0001,corner.x+.0001);
	float reach = length(corner);
	bite += .008*sin(12.*angle+reach*16.)*exp(-9.*reach)*smoothstep(.0,.038,reach);
	float slack = .016*sin(27.*u+3.*t+1.8*clock)+.004*sin(64.*u-7.*t-clock);
	float ripple = .017*sin(21.*t-2.4*clock+4.*u)+.019*cos(10.*u-2.*t+clock);
	float gathered = sin(36.*u+9.*t+2.*sin(t*5.+u*7.))*.018;
	pt.y += weight*(arch*(high*(.38+.053*cos(7.*u)) + slack) - bite + span*(ripple+gathered));
	pt.x += weight*arch*(.035*sin(clock+5.*t)+.025*sin(t*7.));
	pt.z += weight*span*(.03*cos(clock*1.6+5.*u)+.019*sin(14.*u+3.*t));
	float seam = abs(u-.5);
	pt.x += fold*(.5-seam)*.012;
	// Tuck the corners between the pads. Keep a continuous profile through
	// the last fold without turning either surface through itself.
	float roll = smoothstep(.32,1.,fold);
	pt.x += .012*roll*sin(4.*PI*u);
	pt.z += .008*roll*sin(4.*PI*t);
	pt.y += roll*(.006*(cos(6.*PI*u)+cos(4.*PI*t)-2.)+.022*arch);
	pt.y += .009*fold*span;
	float pinch = smoothstep(.0,.024,reach)*(1.-smoothstep(.024,.14,reach));
	pt.y += pinch*.007*sin(angle*7.);
	pt.y = max(pt.y,.80);
	return pt;
}
void vertex(){
	VERTEX=cloth_at(UV);
	NORMAL=normalize(cross(cloth_at(UV+vec2(0.,.001))-VERTEX,cloth_at(UV+vec2(.001,0.))-VERTEX));
}
void fragment(){
	vec2 edge=min(UV,1.-UV);
	float border=min(edge.x,edge.y);
	float hem=1.-smoothstep(.018,.021,border);
	float stitch=(1.-smoothstep(.0005,.0025,abs(border-.031)))*smoothstep(-.5,.3,cos(331.*(UV.x+UV.y)));
	vec2 weave_uv=UV*vec2(2.23,2.35);
	float thread=texture(cotton,weave_uv).r;
	vec3 flax=vec3(.99,.945,.838)*(.5+.77*thread);
	flax=mix(flax,vec3(.39,.579,.597),.66*hem+.86*stitch);
	float shine = sin(16.*UV.y-4.*clock+sin(UV.x*12.+clock)*1.8)+.56*cos(UV.x*31.+4.*UV.y+clock);
	float ripple=pow(clamp(1.-abs(shine)*.81,.0,1.),4.);
	float light=smoothstep(.4,.75,glow+.26*shine);
	vec3 sea=mix(vec3(.109,.368,.492),vec3(.425,.825,.826),.64+.25*shine);
	sea += ripple*vec3(.54,.47,.32);
	float energy=(.85-.35*hem)*glow;
	// Three fish sewn into the cloth, independent of the projected swimmers.
	for(int i=0;i<3;i++){
		vec2 pos = vec2(.25+.102*float(i),.836+.02*sin(5.*float(i)));
		vec2 p = (UV-pos)*vec2(1.,mix(1.4,.50,fold));
		if(i==2){p*=1.27;}
		float line = abs(length(p*vec2(.79,1.51))-.021);
		float tail = min(max(abs(abs(p.y)-(p.x-.026)*.94),abs(p.x-.035)-.009),max(abs(p.x-.044),abs(p.y)-.017));
		float eye = length(p+vec2(.014,.002));
		float gap = min(min(tail,line),eye-.001);
		float footprint = clamp(fwidth(gap)*.55,.001,.009);
		float ink = 1.-smoothstep(.0027-footprint,.0027+footprint,gap);
		flax=mix(flax,i==2?vec3(.81,.226,.16):vec3(.094,.316,.372),ink);
	}
	vec3 water=mix(flax,sea,energy);
	vec4 dye=texture(fish,UV);
	water=mix(water,dye.rgb/max(.02,dye.a),clamp(dye.a,0.,1.));
	ALBEDO=water*(.62-.21*glow);
	EMISSION=water*(.19+energy*.64+light*.074)+.036*vec3(1.,.777,.44);
	vec2 knot = (UV-vec2(.454,.83))*vec2(1.,.62);
	EMISSION += departure * exp(-46.*length(knot)) * vec3(1.,.57,.17);
	ROUGHNESS=.85;
}
