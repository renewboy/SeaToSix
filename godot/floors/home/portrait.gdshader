shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D jersey : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Per-arm detail follows the original UVs through the skinned wrist and fingers.
// R stores relief and pigment, G the warm/cool shift, B the nail plate.
uniform sampler2D age_detail : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool skin;
uniform bool portrait;
uniform bool cotton;
uniform bool sleeve;
varying vec3 tailored;
uniform mat3 turn;
uniform mat3 chest;
uniform vec4 face;
uniform float youth;
uniform float voice;
varying vec3 rest;
varying vec2 orbit;
varying float closure;

float bell(vec2 v) {return exp(-dot(v,v));}

// All facial pieces, including the separate lips, ears and nose, sample
// one continuous displacement field in the original head coordinates.
vec3 younger(vec3 p) {
	float x=p.x+.003;
	float y=p.y-.073*x;
	float front=smoothstep(.007,.056,p.z);
	float chin=bell(vec2(x/.053,(y-.826)/.029));
	float jaw=bell(vec2((abs(x)-.051)/.027,(y-.842)/.031));
	float cheek=bell(vec2((abs(x)-.035)/.024,(y-.864)/.016));
	float brow=bell(vec2((abs(x)-.025)/.022,(y-.906)/.014));
	float temple=smoothstep(.865,.963,y);
	float crown=smoothstep(.91,1.,y);
	vec2 eye=vec2(x-sign(x)*.024,y-.89);
	float socket=bell(eye/vec2(.017,.012));
	vec3 d=vec3(-.077*x*temple,-.011*crown,-.006*temple*temple);
	d.x+=front*(sign(x)*(.0023*cheek-.0075*jaw)+.085*eye.x*socket);
	d.y+=front*(.0049*jaw+.0041*cheek+.003*brow-.0036*chin+.35*eye.y*socket);
	d.z+=front*(.004*cheek-.0024*jaw+.0036*chin+.0016*socket);
	return d*smoothstep(.778,.817,y);
}

void vertex() {
	tailored=VERTEX;
	rest=vec3(UV2,COLOR.b-.5);
	vec2 eye = rest.x<0.?vec2(-.0282,.888):vec2(.0193,.892);
	vec2 d = (rest.xy-eye)*2.1;
	d.y -= .082*d.x;
	orbit = d;
	closure = rest.x<0.?face.x:face.y;
	if(youth>0.){
		if(portrait){
			VERTEX+=turn*younger(rest)*youth;
		} else if(cotton && !sleeve){
			float waist=smoothstep(.453,.568,rest.y)*(1.-smoothstep(.57,.682,rest.y));
			VERTEX-=chest*vec3(.135*rest.x,0.,.18*rest.z)*waist*youth;
		}
	}
	if (portrait && rest.z>.026) {
		float live = smoothstep(.027,.051,rest.z);
		float lid = (1.-smoothstep(.005,.028,abs(d.x)))*(1.-smoothstep(.009,.024,abs(d.y)));
		float squeeze = min(.95,closure*.91+.057*face.z);
		vec3 shift = vec3(.0014*face.w*bell(d/vec2(.013,.009)), -(d.y+.004)*lid*squeeze,.0019*closure*lid);
		vec2 q = (rest.xy-vec2(-.0024,.844))*2.1;
		float mouth = q.y-.074*q.x;
		float cheeks = bell(vec2((abs(q.x)-.060)/.042,(mouth-.049)/.031));
		float corner = bell(vec2((abs(q.x)-.048)/.026,mouth/.025));
		float smile = face.z-.53;
		shift.x += sign(q.x)*smile*(.009*corner+.004*cheeks);
		shift.y += smile*(.019*corner+.008*cheeks);
		shift.z += smile*.007*cheeks;
		shift.y -= .005*max(smile,0.)*bell(vec2(q.x/.027,(mouth+.009)/.011));
		shift.y -= .009*voice*bell(vec2(q.x/.039,(mouth+.016)/.016));
		VERTEX += turn*shift*(live/2.1);
	}
}

void fragment(){
	vec3 color=texture(pigment,UV).rgb;
	if(portrait){
		if(rest.z>.026){
			vec2 mouth = (rest.xy-vec2(-.0024,.844))*2.1;
			mouth.y -= .074*mouth.x+.005*pow(mouth.x/.04,2.);
			float lip_gap = bell(vec2(mouth.x/.032,(mouth.y+.002)/(.001+.004*voice)));
			color = mix(color,vec3(.188,.044,.025),voice*lip_gap*.81);
			float lip=orbit.y+.0041+.0033*pow(abs(orbit.x/.026),2.);
			float blink=smoothstep(.47,.96,closure);
			float cap=(1.-smoothstep(.020,.028,abs(orbit.x)))*(1.-smoothstep(.007,.013,abs(lip-.002)));
			float lash=1.-smoothstep(.001,.0033,abs(lip));
			color = mix(color,mix(vec3(.88,.62,.465),vec3(.31,.147,.109),lash),blink*cap);
			float blush=bell(vec2((abs(rest.x)-.038)/.019,(rest.y-.865)/.017));
			color=mix(color,color*vec3(1.1,.923,.882),(.28+.31*face.z)*blush);
		}
		float silver=1.-smoothstep(.031,.133,color.r-color.b);
		float hair=silver*smoothstep(.81,.88,rest.y);
		color=mix(color,color*vec3(.16,.098,.066),hair*youth);
		vec2 eyes = orbit-vec2(-.004,.003);
		float gleam=exp(-dot(eyes,eyes)*144000.)*smoothstep(.04,.055,rest.z);
		color += vec3(.33,.35,.37)*gleam*(1.-closure);
		if(rest.z>.03){
			float mid = 1.-smoothstep(.044,.062,abs(rest.x));
			float skin_area=smoothstep(.807,.832,rest.y)*(1.-smoothstep(.897,.929,rest.y))*mid;
			float eye_mask=bell(orbit/vec2(.029,.013));
			float lip_mask=bell((rest.xy-vec2(-.002,.845))/vec2(.021,.006));
			float detail=(1.-eye_mask)*(1.-lip_mask);
			vec3 soft=textureLod(pigment,UV,3.1).rgb;
			vec3 warmth=mix(vec3(.79,.411,.271),vec3(.947,.614,.453),smoothstep(.826,.88,rest.y));
			color=mix(color,mix(soft,warmth,.49),.84*youth*skin_area*detail);
			color*=1.+youth*lip_mask*vec3(.12,-.12,-.074);
		}
		color=mix(color,vec3(.977,.708,.586),.11*youth*(1.-silver));
	}
	float nail = 0.;
	if (skin && !portrait) {
		vec3 detail = texture(age_detail, UV).rgb;
		float age = 1. - .69 * youth;
		float relief = (detail.r - .5) * mix(age, 1., detail.b);
		float flush = (detail.g - .5) * (.61 + .39 * age);
		nail = detail.b;
		color *= 1. + relief + vec3(.32, -.37, -.55) * flush;
		color = mix(color, color * vec3(1.04, 1.09, 1.12) + vec3(.015,.022,.021), nail);
	}
	if(cotton && youth>0.) {
		// Preserve the scale of the tiny flower print over the accordion folds.
		vec2 q = vec2(rest.x+.43*rest.z,rest.y-.26*rest.z)*27.;
		q.x+=floor(q.y)*.5;
		float seed = sin(dot(floor(q),vec2(18.52,49.1)));
		vec2 v = fract(q)-.5 + .091*vec2(seed,sin(23.*seed));
		float r = length(v);
		float phi = atan(v.y,v.x+.00001)+seed;
		float flower = 1.-smoothstep(.099,.173,r-.050*cos(5.*phi));
		float bud = 1.-smoothstep(.024,.058,r);
		float branch = 1.-smoothstep(.009,.049,abs(v.x+.53*v.y));
		vec3 fabric = vec3(.104,.38,.398)+.037*seed;
		fabric += vec3(.131,.133,.094)*branch;
		fabric = mix(fabric,mix(vec3(.925,.795,.697),vec3(.916,.588,.354),bud),flower);
		color = mix(color,fabric*(.69+.61*color.b),.9*smoothstep(.14,.95,youth));
	}
	if(cotton) color*=.858+.227*texture(jersey,vec2(rest.x+rest.z*.48,rest.y)*5.6).r;
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	ALBEDO=color*(skin?.45:.72);
	EMISSION=color*(skin?vec3(.629,.615,.608):vec3(.211,.223,.249))+rim*vec3(.102,.081,.049);
	if(portrait) EMISSION += color*(.094+.069*youth)+vec3(.073,.062,.042)*rim;
	SPECULAR=skin ? mix(.091,.27,nail) : .143;
	ROUGHNESS=skin ? mix(.72,.45,nail) : .83;
}
