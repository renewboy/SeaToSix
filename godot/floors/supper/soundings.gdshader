shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 moon;
uniform float clock;
uniform float tide;
uniform float chime;
uniform vec4 lamps;
uniform bool tabletop;
uniform vec3 drop;
varying vec2 site;
varying vec3 to_eye;
varying float crest;

void vertex(){
	vec2 p=VERTEX.xz;
	float scale=tabletop?1.:.115;
	site=p*scale;
	float d=length(site-drop.xy);
	crest=.62*sin(91.*site.y+38.*site.x+clock*1.83)+.38*cos(133.*site.y-41.*site.x-clock*2.7);
	float ripple=sin(316.*d-11.*clock)*drop.z*exp(-5.1*d);
	VERTEX.y+=(.0017*crest+.0026*ripple)/scale;
	to_eye=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float beam(float d){
	return .35*exp(-d*14.)+.64*exp(-d*39.);
}

void fragment(){
	vec2 t=clock*vec2(.023,-.018);
	vec4 a=texture(waves,site*vec2(2.6,4.2)+t)-.5;
	vec4 b=texture(waves,site*vec2(6.2,9.1)-t*.79+a.gr*.19)-.5;
	vec4 c=texture(waves,site*vec2(12.8,17.)+b.xy*.13+t)-.5;
	vec2 detail=a.gb+.66*b.rb+.49*c.gr;
	vec3 n=normalize(vec3(detail.x*.54,1.,detail.y*.45+crest*.12));
	vec3 ray=reflect(-normalize(to_eye),n);
	float wave=dot(detail,vec2(.68,.44))+.21*crest;
	float moonlight=length((ray-normalize(moon)).xy*vec2(1.73,.61));
	float sparkle=exp(-moonlight*9.6)+1.1*exp(-moonlight*37.);
	float sky=smoothstep(.051,.48,ray.y);
	vec3 water=mix(vec3(.024,.107,.216),vec3(.031,.359,.481),sky);
	water+=vec3(.037,.17,.194)*wave;
	float glint=smoothstep(.029,.46,abs(detail.x)+.24*wave);
	float alpha=1.;
	if(tabletop){
		float distance_l=length(site-drop.xy);
		float wake=pow(max(.0,cos(271.*distance_l-10.*clock+.8*b.r)),3.)*exp(-5.7*distance_l)*drop.z;
		float footprint=min(length(site-vec2(-.158,.042))-.101,min(length(site-vec2(.211,-.089))-.129,length(site-vec2(.313,.153))-.054));
		float contact=exp(-abs(footprint+.006*wave)*87.);
		float reflection=site.x+.052*detail.x+.047*site.y;
		vec3 lamp=vec3(.14,.84,.72)*beam(abs(reflection+.43))*lamps.x;
		lamp+=vec3(1.,.25,.29)*beam(abs(reflection-.444))*lamps.y;
		lamp+=vec3(.18,.57,1.)*beam(abs(reflection-.178))*lamps.z;
		lamp+=vec3(1.,.53,.129)*beam(abs(reflection+.147))*lamps.w;
		water+=lamp*(.28+1.77*glint+.38*chime);
		water+=vec3(.52,.86,1.)*(wake+.33*contact)*(.64+.69*glint);
		float edge=length((site-vec2(.055,-.014))*vec2(.83,1.31))+.048*wave;
		float wash=1.-smoothstep(.28+.36*tide,.32+.39*tide,edge);
		alpha=(.12+.61*tide+.22*chime+.34*glint+.71*wake)*wash;
		sparkle*=.34;
	}else{
		float far=1.-smoothstep(-.18,.57,site.y);
		water+=vec3(.122,.132,.24)*far;
		float quay=beam(abs(ray.x+.155+detail.y*.066)) + .56*beam(abs(ray.x-.228+detail.x*.119));
		water+=quay*vec3(1.,.63,.31)*glint*(.57+.43*tide);
	}
	water+=sparkle*vec3(.79,.94,1.)*(.74+.49*chime);
	ALBEDO=OUTPUT_IS_SRGB?water:pow(max(vec3(0.),water),vec3(2.2));
	ALPHA=clamp(alpha,0.,1.);
}
