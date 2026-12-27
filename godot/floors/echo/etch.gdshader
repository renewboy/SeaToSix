shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D plaster : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fleck : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tide;
uniform float front;
uniform float clock;
uniform float arrival;
uniform float flash;
uniform vec2 reply;
uniform float shell;
uniform float school;
uniform vec4 music = vec4(0.);
uniform float measure;
uniform vec2 trace;
varying vec3 site;
varying float station;
varying float pen;
varying float taper;
varying float coverage;

void vertex() {
	station = UV2.x;
	pen = float(UV2.y>0.);
	vec3 pivot = vec3(0.,1.38,0.);
	vec3 ray = normalize(vec3(.261,.477,-.924));
	vec3 p = VERTEX - pivot;
	// Evaluate the curl continuously at shared positions, including the septa.
	float d = max(1.,dot(p,vec3(.0,.2065,-.97845)));
	float joint = clamp((log(d/5.3)/.128+1.52)/18.79,.0,1.);
	float u = smoothstep(.016,.91,joint);
	float opened = smoothstep(joint*.78,joint*.78+.2,shell);
	float turn = 1.58 * u * (1.-opened);
	float c = cos(turn), s = sin(turn);
	vec3 q = c*p + s*cross(ray,p) + (1.-c)*dot(p,ray)*ray;
	// In quiet air the upper flights form a few straight runs around a
	// rectangular shaft. As the vibration reaches each turn it unfurls.
	vec3 right = vec3(1.,0.,0.);
	vec3 up = vec3(.0,.97845,.2065);
	vec2 across = vec2(dot(q,right),dot(q,up))/d-vec2(.26156,.27742);
	vec2 r = across*vec2(.76,1.11);
	float scale = length(r)/max(.001,max(abs(r.x),abs(r.y)));
	float chamber = sin(joint*117. + 2.*sin(38.*joint));
	float scallop = .026*chamber + .006*cos(joint*327.);
	float corner = mix(1.+scallop*smoothstep(.0,.22,joint),scale,(1.-opened)*.94);
	q += (right*across.x+up*across.y)*d*(corner-1.);
	// The left return runs behind the real room beyond the landing window.
	float recess = 1.-smoothstep(-.31,-.14,q.x/d);
	q *= 1.+.47*recess;
	VERTEX = pivot + q;
	site = p;
	taper = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
	// Conserve line energy below a pixel by enlarging the tube, then attenuating
	// its contrast. This keeps distant rails continuous during the push-in.
	float pixel = max(.0001,-2.*taper/(PROJECTION_MATRIX[1].y*VIEWPORT_SIZE.y));
	float radius = max(UV2.y,.58*pixel);
	coverage = mix(1.,pow(clamp(UV2.y/radius,0.,1.),.68),pen);
	VERTEX += NORMAL*(radius-UV2.y)*pen;
}

void fragment() {
	vec2 p = vec2(site.x+.53*site.z,site.y-.71*site.z);
	float fine = texture(plaster,p*.68).r;
	float tooth = texture(fleck,p*.197).r;
	float wash = texture(fleck,site.xy*.167+vec2(.003,.002)*clock).r;
	float hatching = texture(plaster,p*vec2(.171,2.737)).r;
	float colour = clamp(.22+.48*fine+.89*tooth,.51,1.25);
	float reach = smoothstep(station*.78,station*.78+.23,tide);
	float answer = exp(-abs(.75*station-reply.x)*23.)*reply.y;
	float awake = clamp(reach+answer*.65+flash*.38,0.,1.);
	float shimmer = trace.y*exp(-abs(station-trace.x)*22.);
	awake = max(awake,shimmer);
	float pulse = exp(-abs(front-station)*18.)*smoothstep(0.,.27,tide);
	float key = abs(dot(normalize(NORMAL),normalize(vec3(.29,.87,.41))));
	float chalk = max(.03,.39*fine+.62*tooth+.31*hatching-.376);
	vec3 wall = vec3(.009,.041,.091) + vec3(.037,.117,.191)*chalk;
	wall += COLOR.rgb*(.098+.11*key)*colour;
	wall += vec3(.039,.112,.158)*reach*(.6+key)*(.54+wash);
	float haze = smoothstep(4.,35.,-taper);
	float home = pow(station,4.);
	vec3 edge = mix(COLOR.rgb,vec3(.961,.786,.544),home*(.49+.43*arrival));
	float silver = .43+.53*colour+.084*key;
	float tracery = .063+.866*awake+.47*pulse;
	tracery += .079*(1.-smoothstep(.12,.48,station))*(1.-shell);
	wall *= .37+.63*awake;
	vec3 line = edge*silver*(tracery+.23*flash)*(.782+.19*haze);
	vec3 result = mix(wall,line+wall*.26,pen*coverage);
	result += vec3(.139,.074,.018)*home*(.17+tide*.71);
	result += vec3(1.,.515,.157)*answer*(.09+.67*pen*coverage);
	result += vec3(.406,.234,.112)*school*(.18+.44*pen*coverage);
	result *= .46+.54*max(awake,1.-smoothstep(.17,.42,station));
	result += vec3(.047,.106,.139)*pulse;
	result += (1.-awake)*vec3(.017,.056,.111)*(.71+.36*wash);
	result += pen*coverage*(1.-awake)*vec3(.046,.082,.114)*(1.-smoothstep(.22,.61,station));
	float pearl = .66 + .15*sin(station*39. + wash*2.) + .19*tooth;
	result += awake * vec3(.17,.116,.055)*pearl*chalk*(.42+.58*pen);
	result = mix(vec3(.003,.009,.029),result,.055+.945*smoothstep(.0,.47,awake+.38*pulse));
	result += vec3(.42,.8,.98)*shimmer*(.32+pen*.64);
	if (music.w > 0.) {
		float cycle = station*3.-measure;
		float stripe = .5+.5*cos(cycle*6.283185);
		float crest = .54*pow(stripe,4.)+.94*pulse;
		float edge_light = (.15+.85*pen*coverage)*(.24+.73*crest);
		vec3 pigment = mix(music.rgb,vec3(1.,.76,.37),.6*crest);
		result = mix(result,result*mix(vec3(.62,.39,.78),pigment,.5)+
			pigment*edge_light*(.79+.24*wash)+vec3(.22,.13,.09)*crest, music.w);
	}
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
