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
uniform vec4 train;
uniform float taut;
uniform vec2 repair;
uniform vec4 mending;
uniform float tension;
uniform float tap;
uniform float answer;
uniform float title_strength;
uniform float gathered;
uniform float contact;
uniform sampler2D sampler_art : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform float sewn_in = 0.;
uniform float first_wave = 1.;
uniform sampler2D lettering : filter_linear,repeat_disable;

vec3 cloth_at(vec2 uv){
	float t=uv.y;
	float u=uv.x;
	vec3 a=mix(far_left,far_right,u);
	vec3 b=mix(near_left,near_right,u);
	vec3 pt=mix(a,b,t);
	float span=sin(PI*u);
	float flatness=mending.z*(1.-smoothstep(.22,.54,t));
	float panel = title_strength*smoothstep(.42,.67,t);
	float soften=(1.-.93*flatness)*(1.-panel*.96);
	pt.x+=memory*(u-.5)*.68*sin(PI*t)*(1.-flatness);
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
	float gathers = sin(36.*u+9.*t+2.*sin(t*5.+u*7.))*.018;
	pt.y += weight*(arch*(high*(.38+.053*cos(7.*u)*(1.-taut)*soften) + slack*soften*(1.-taut)) - bite*(1.-taut) + span*(ripple+gathers)*soften*(1.-taut));
	pt.x += weight*arch*soften*(.035*sin(clock+5.*t)+.025*sin(t*7.));
	pt.z += weight*span*soften*(.03*cos(clock*1.6+5.*u)+.019*sin(14.*u+3.*t));
	pt.y += panel*(.061-.101*smoothstep(.665,.984,t))*smoothstep(.06,.25,span);
	vec2 offset = (vec2(t)-train.xz)*vec2(5.,6.);
	pt.y += weight*arch*(1.-.88*taut)*dot(train.yw,exp(-offset*offset));
	float seam = abs(u-.5);
	pt.x += fold*(.5-seam)*.012;
	// Tuck the corners between the pads. Keep a continuous profile through
	// the last fold without turning either surface through itself.
	float roll = smoothstep(.32,1.,fold);
	pt.x += .003*roll*sin(4.*PI*u);
	pt.z += .003*roll*sin(4.*PI*t);
	pt.y += roll*(.003*(cos(6.*PI*u)+cos(4.*PI*t)-2.)+.027*arch);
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
	// Running stitches in two colours, then a short strip of replacement
	// cotton beneath the bent tail. Its last knot is the departure point.
	float neat = smoothstep(.22,.89,fold);
	vec2 patch = (UV-(repair+vec2(-.033,.024)))*vec2(1.,mix(1.25,.56,neat));
	patch.x += .12*patch.y;
	vec2 corner = abs(patch)-vec2(.086,.049);
	float edge_distance = length(max(corner,vec2(0.)))+min(max(corner.x,corner.y),0.)-.012;
	float softness = clamp(fwidth(edge_distance),.0005,.011);
	float darn = 1.-smoothstep(-softness,softness,edge_distance);
	float needle = max(0.,cos(171.*(patch.x+patch.y)));
	float darning = (1.-smoothstep(.001,.002+softness,abs(edge_distance+.011)))*(.28+.72*needle);
	flax *= 1.-.18*darning;
	flax = mix(flax,vec3(.981,.758,.532)*(.63+.68*thread),.45*darn);
	flax = mix(flax,vec3(.651,.241,.136),.68*darning);
	for(int i=0;i<3;i++){
		vec2 pos = vec2(.254+.167*float(i),.656+.016*sin(5.*float(i)));
		if(i==2) pos = repair+vec2(-.061,.028);
		vec2 p = (UV-pos)*vec2(1.,mix(1.27,.49,neat));
		p.y += p.x*(i==1 ? .13 : -.083);
		if(i==2) p*=1.14;
		float oval = length(p*vec2(.79,1.51))-.031;
		vec2 q = p-vec2(.039,0.);
		if(i==2) q.y += .62*max(q.x,0.);
		float tail = min(max(abs(q.y)-.62*q.x,abs(q.x-.015)-.015),.1);
		float eye = length(p+vec2(.019,.002));
		float gap = min(min(abs(tail),abs(oval)),eye-.001);
		float footprint = clamp(fwidth(gap)*.51,.0008,.008);
		float outline = 1.-smoothstep(.0036-footprint,.0036+footprint,gap);
		float satin = (1.-smoothstep(-.004,.003,min(oval,tail)))*(.64+.24*cos(409.*(p.x+.4*p.y)));
		vec3 floss = i==2?vec3(.841,.085,.037):vec3(.042,.262,.388);
		flax=mix(flax,floss,clamp(outline+.65*satin,0.,1.)*first_wave);
	}
	energy *= 1.-neat;
	float free_tail = 1.-smoothstep(.044,.094,length((UV-repair)*vec2(1.,.6)));
	energy *= 1.-free_tail*.62*(1.-memory);
	vec3 water=mix(flax,sea,energy);
	vec2 sampler_uv=(UV-vec2(.052,.058))/vec2(.896,.5);
	vec4 collected=texture(sampler_art,sampler_uv);
	float yarn_light=.79+.18*cos(15.*UV.x+21.*UV.y)+.085*cos(719.*UV.x+235.*UV.y);
	water=mix(water,collected.rgb/max(.02,collected.a)*yarn_light,
		collected.a*sewn_in*(1.-fold)*(.84-.48*memory));
	vec4 dye=texture(fish,UV);
	vec2 under = UV-mending.xy;
	float covering = smoothstep(-.01,.013,under.x)*(1.-smoothstep(.013,.031,abs(under.y)))*(1.-smoothstep(.029,.039,under.x));
	water=mix(water,dye.rgb/max(.02,dye.a),clamp(dye.a,0.,1.)*(1.-covering*mending.z));
	// The hem seen from underneath. A crooked fan of satin stitches
	// grows up to the hole that the physical strand enters.
	float seam = clamp(under.x/.033,0.,1.);
	float lead = .023*(1.-seam);
	float edge_width = max(.001,fwidth(under.x));
	float edge_y = max(.001,fwidth(under.y));
	float lobes = abs(under.y-.29*lead)-(.004+lead*.82);
	float notch = .009*(1.-smoothstep(.0,.016,abs(under.y-.009)));
	float extent = max(notch-under.x,under.x-.037);
	float fringe = max(lobes,extent);
	float texel = max(edge_width,edge_y);
	float reveal = mending.z*(1.-smoothstep(mending.w-.04,mending.w+.065,seam));
	float fan = 1.-smoothstep(-texel,texel,fringe);
	float sheen=.51+.49*cos(42.*seam+33.*under.y);
	float holes = 1.-smoothstep(.0,.0025+texel,abs(fringe));
	vec3 silk = mix(vec3(.52,.029,.013),vec3(1.,.223,.058),sheen);
	water = mix(water,vec3(.94,.85,.65),mending.z*.44*(1.-smoothstep(.002,.024,fringe)));
	water = mix(water,silk,reveal*fan);
	water = mix(water,vec3(.47,.022,.011),reveal*holes);
	// A line of backstitches remains on the folded fish, ending at the knot.
	vec2 join = (UV-repair)*vec2(1.,mix(1.27,.49,neat));
	float s = clamp(-join.x/.026,0.,1.);
	float bound = abs(join.y-.018*s)-.005;
	float tack = max(bound,abs(join.x+.011)-.015);
	float satin = 1.-smoothstep(-.001,.002+texel,tack);
	float sewn = max(satin,.94*(1.-smoothstep(.003,.007+texel,length(join))));
	water=mix(water,mix(vec3(.65,.021,.012),vec3(1.,.217,.065),.53+.44*cos(24.*s)),sewn*(1.-memory));
	ALBEDO=water*(.62-.21*glow);
	EMISSION=water*(.19+energy*.64+light*.074)+.036*vec3(1.,.777,.44);
	vec2 knot = (UV-repair)*vec2(1.,.62);
	EMISSION += departure * exp(-46.*length(knot)) * vec3(1.,.57,.17);
	EMISSION += mending.z*exp(-34.*length(under-vec2(.033*mending.w,.023*(1.-mending.w))))*vec3(.77,.36,.06)*(.19+.32*tension);
	vec2 title = (UV-vec2(.5,.846))/vec2(.48,.128)+.5;
	float coverage = texture(lettering,title).a*title_strength;
	float seam_light = .67+.26*sin(417.*UV.x+217.*UV.y);
	vec3 embroidery = vec3(.034,.216,.315)*seam_light;
	ALBEDO = mix(ALBEDO,embroidery,coverage);
	EMISSION = mix(EMISSION,embroidery*.38,coverage);
	vec2 hand = min(vec2(UV.x,UV.y),vec2(1.-UV.x,UV.y));
	float pinch = exp(-12.*length(hand));
	EMISSION += vec3(.96,.51,.193)*pinch*gathered*(.61+.29*sin(4.*clock)+contact);
	vec2 glow_at = (UV-vec2(.07,.05))*vec2(.86,1.);
	float halo = exp(-7.*length(glow_at));
	EMISSION += vec3(1.,.81,.37)*halo*(tap*2.2+answer*.68);
	ROUGHNESS=.85;
}
