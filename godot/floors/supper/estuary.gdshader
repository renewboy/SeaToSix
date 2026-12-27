shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform sampler2D waves : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float clock;
uniform vec3 disk;
uniform vec2 hull;
uniform vec2 shoal[3];
uniform float wash;
uniform float height;
varying vec2 site;
varying float lift;
varying flat vec3 eye;
varying vec2 slope;
void vertex() {
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz+vec3(.185,.084,-.60);
	vec2 q=VERTEX.xz+vec2(.185,-.60);
	vec2 d=q-hull;
	float crest=125.*q.y+39.*q.x-clock*2.8;
	float crossing=203.*q.y-77.*q.x+clock*3.5;
	float ripple=412.*length(d)-clock*6.;
	float wake=.00114*exp(-64.*length(d))*(.64+.76*height);
	lift=.00061*(sin(crest)+.39*sin(crossing))+wake*sin(ripple);
	slope=.00061*(cos(crest)*vec2(39.,125.)+.39*cos(crossing)*vec2(-77.,203.));
	slope+=wake*125.*cos(ripple)*normalize(d+.000001);
	VERTEX.y+=lift;
	site=q;
}
void fragment() {
	vec2 t=clock*vec2(.017,-.035);
	vec2 q=site*vec2(3.9,7.6);
	vec4 a=texture(waves,q+t)-.5;
	vec4 b=texture(waves,q*vec2(1.68,2.27)-t*.67+a.gr*.29)-.5;
	vec4 c=texture(waves,q*4.+b.xy*.19+t)-.5;
	float wave=a.g+.61*b.b+.44*c.r+lift*149.;
	float shore=smoothstep(.089,.79,-site.y);
	vec2 micro=a.rb+.59*b.gb+.31*c.gr;
	vec2 ripple=micro*vec2(.071,.147)+slope*.54;
	vec3 n=normalize(vec3(-ripple.x,1.,-ripple.y));
	vec3 view=normalize(eye-vec3(site.x,.084+lift,site.y));
	vec3 ray=reflect(-view,n);
	vec3 source=normalize(disk-eye);
	float heading=ray.x-source.x;
	float streak=heading+micro.x*.119;
	float glitter=length(vec2(streak*1.12,(ray.y-source.y)*.83));
	float reach=exp(-abs(streak)*10.6);
	float hot=1.-smoothstep(.023,.126,glitter);
	float bright=clamp(.31+.64*wave+.39*micro.x+.29*c.b,.0,1.);
	float glittering=smoothstep(.41,.81,bright);
	vec3 deep=mix(vec3(.063,.128,.214),vec3(.295,.237,.351),clamp(.39+.73*wave,.0,1.));
	vec3 warm=mix(vec3(.314,.174,.301),vec3(.847,.369,.243),.42+.49*wave);
	vec3 sea=mix(deep,warm,.084+.79*shore);
	float orange=clamp(.28+.72*ray.y+.94*glittering+.31*bright,0.,1.);
	sea+=vec3(.457,.154,.086)*glittering;
	sea=mix(sea,vec3(.964,.483,.262),.47*exp(-abs(heading)*5.)*(.38+.62*orange));
	sea+=vec3(1.,.524,.248)*reach*(.12+glittering*1.6);
	sea+=vec3(.944,.69,.433)*hot*(.39+.69*bright);
	sea+=vec3(.467,.287,.155)*smoothstep(.71,.98,shore);
	// The low headlands interrupt the reflected sky on either side.
	float angle=(site.x-eye.x)/max(.011,eye.z-site.y);
	float cliff=smoothstep(.037,.31,abs(angle-.058)+.04*micro.x);
	float reflected=cliff*smoothstep(.134,.96,shore);
	sea=mix(sea,vec3(.23,.146,.267)+.091*wave,.73*reflected);
	float pier=exp(-abs(angle+.397+.013*micro.x)*41.)*smoothstep(.16,.62,shore);
	sea+=vec3(1.,.57,.24)*pier*(.17+.67*glittering)*(.8+.33*cos(clock*3.3));
	// A ray through the reflected sail cuts a broken, tapered image into the waves.
	vec2 delta=site-hull;
	float ahead=delta.y;
	float jitter=.009*micro.x+.0024*c.g;
	float focus_x=delta.x-ahead*view.x/max(.28,view.z)+jitter;
	float mast=smoothstep(-.004,.002,ahead)*(1.-smoothstep(.062,.136,ahead));
	float beam=max(.001,.012-.114*max(.0,ahead));
	float canvas=1.-smoothstep(beam*.68,beam+.002,abs(focus_x));
	vec3 flax=mix(vec3(.998,.714,.426),vec3(.89,.273,.093),exp(-abs(ahead-.039)*381.));
	sea=mix(sea,flax,canvas*mast*(.36+.42*bright));
	float trail=length(vec2(focus_x,.39*delta.y));
	sea*=1.-.91*exp(-115.*trail);
	for(int i=0;i<3;i++){
		vec2 offset=site-shoal[i];
		float dist=length(offset*vec2(1.,.67));
		float circle=exp(-dist*141.)*max(.0,sin(1087.*dist-clock*5.+float(i)));
		sea*=1.-.47*exp(-163.*dist);
		sea+=vec3(.441,.585,.646)*circle;
	}
	float foam=pow(max(.0,sin(389.*length(delta)-clock*6.+a.b*2.)),3.);
	sea+=vec3(.98,.79,.56)*exp(-49.*length(delta))*(foam*.48+max(0.,lift*391.));
	ALBEDO=sea;
	ALPHA=wash;
}
