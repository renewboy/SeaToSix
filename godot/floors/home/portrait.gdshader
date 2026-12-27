shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D summer_skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D jersey : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Per-arm detail follows the original UVs through the skinned wrist and fingers.
// R stores relief and pigment, G the warm/cool shift, B the nail plate.
uniform sampler2D age_detail : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool skin;
uniform bool portrait;
uniform bool cotton;
uniform bool sleeve;
uniform bool collar;
uniform mat3 arm;
uniform vec4 elbow; // pose-space pivot, axial rotation
uniform vec4 arm_axis; // bisector of the two bones, axial displacement
uniform sampler2D needlework : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat3 turn;
uniform mat3 chest;
uniform vec4 face;
uniform float youth;
uniform float voice;
varying vec3 rest;
varying float closure;
varying float lining;

float bell(vec2 v) {return exp(-dot(v,v));}

uniform vec3 spine;
uniform vec3 head;
uniform vec3 neck_at;

float bump(float x) {return exp(-x*x);}

// Godot supplies post-skin VERTEX. Invert the two weighted axes at the
// collar to recover continuous bind depth, including the lips and ears.
// UV2 contains exact bind x/y. Both pivots are in figure space.
float bind_depth(vec3 v,vec2 xy,float w) {
	vec3 p=vec3(xy,0.);
	vec3 base=mix(spine+chest*(p-spine),neck_at+turn*(p-head),w);
	vec3 axis=mix(chest[2],turn[2],w);
	return dot(v-base,axis)/dot(axis,axis);
}

vec2 lid_centre(float x){
	return x<-.004 ? vec2(-.0282,.888) : vec2(.0193,.892);
}

// Preserve the sculpted landmarks. Changes in age are confined to the
// lower eyelid, cheek fold and soft tissue under the jaw, in bind space.
float smile_fold(vec3 p){
	// The two sides of the smile sit at different heights. Follow the
	// fold from beside each nostril to just outside its lip corner.
	float x=p.x-.001;
	float y=p.y-.087*x;
	float path=.0245-.454*(y-.846);
	float track=bell(vec2((abs(x)-path)/.0085,(y-.852)/.016));
	return track*smoothstep(.0115,.018,abs(x));
}

vec3 younger(vec3 p,vec2 e) {
	float x=p.x+.002;
	float side=abs(x);
	float y=p.y-.078*x;
	float front=smoothstep(.023,.053,p.z);
	float cheek=bell(vec2((side-.034)/.015,(y-.863)/.015));
	float fold=smile_fold(p);
	float bag=bell(vec2(e.x/.018,(e.y+.0078)/.0068))*(1.-smoothstep(-.006,-.002,e.y));
	float jaw=bump((y-.832)/.017);
	vec3 d=vec3(-x*.032*jaw,.00136*jaw,.0);
	// Reduce local depth contrast in the two shallow depressions,
	// without projecting the face, nose or lips onto a new surface.
	float hollow=bell(vec2((side-.035)/.009,(y-.845)/.008));
	float root=clamp(.0568+(y-.846)*.71-.28*(abs(p.x-.001)-.024),.049,.070);
	float cushion=fold;
	cushion*=1.-.81*bell(vec2(x/.015,(y-.843)/.005));
	d.z=front*(.0006*fold-.0011*cheek+.0019*hollow);
	d.z+=.69*cushion*clamp(root-p.z,-.006,.012)*front;
	float lower_lid=.069-.005*pow(side/.033,2.);
	d.z+=.81*bag*clamp(lower_lid-p.z,-.005,.004)*front;
	float brow=smoothstep(.902,.912,y)*(1.-smoothstep(.92,.932,y));
	d.z+=.45*brow*front*clamp(.075-.010*pow(side/.041,2.)-p.z,-.003,.003);
	d.z-=.0015*front*bump((y-.82)/.016);
	d.y-=front*.0012*bell(vec2(x/.023,(y-.844)/.011));
	return d;
}

// The turned cuff, sailor collar and scalloped hem follow the original
// garment's bind coordinates, independent of the sleeve's world rotation.
float cuff_edge(vec3 p) {
	vec2 offset=vec2(abs(p.x)-.108,.724-p.y);
	vec2 axis=vec2(.674,.739);
	float rim=dot(offset,vec2(axis.y,-axis.x));
	return (p.x<0. ? .0916 : .0894)-2.46*rim*rim-dot(axis,offset);
}

float collar_edge(vec3 p) {
	float x=abs(p.x);
	float drop=smoothstep(.033,.053,x)*(1.-smoothstep(.057,.067,x));
	return p.y-(.747+.014*smoothstep(.006,.035,x)-.0085*drop);
}

vec3 summer_cut(vec3 p) {
	if (sleeve) {
		float edge=cuff_edge(p);
		vec3 axis=vec3(.674*sign(p.x),-.739,0.);
		vec3 radial=p-vec3(.108*sign(p.x),.724,-.026);
		radial-=axis*dot(radial,axis);
		float rolled=1.-smoothstep(.012,.030,edge);
		float seam=exp(-pow(abs(edge-.015)/.0035,2.));
		return arm*(radial*(.106*rolled+.036*seam)-axis*.009*rolled);
	}
	if (collar) {
		float petal=smoothstep(.024,.049,abs(p.x))*smoothstep(.006,.027,p.z);
		float rolled=1.-smoothstep(.0,.034,collar_edge(p));
		return chest*vec3(.028*p.x,-.008,.006)*petal*rolled;
	}
	float waist=smoothstep(.453,.568,p.y)*(1.-smoothstep(.57,.682,p.y));
	float hem=1.-smoothstep(.454,.522,p.y);
	vec3 shape=vec3(-.105*p.x,0.,-.13*p.z)*waist;
	shape+=vec3(.05*p.x,.011*pow(abs(p.x)/.137,2.),.059*p.z)*hem;
	return chest*shape;
}

float piping(float d, float width) {
	float feather=max(.0003,fwidth(d)*.49);
	return 1.-smoothstep(width-feather,width+feather,abs(d));
}

vec3 blouse(vec3 p) {
	vec3 natural=vec3(.88,.787,.627);
	vec3 sea=vec3(.055,.248,.359);
	vec3 pearl=vec3(1.,.915,.753);
	if (sleeve) {
		float edge=cuff_edge(p);
		vec3 cloth=mix(sea,natural,smoothstep(.015,.016,edge));
		cloth=mix(cloth,pearl,piping(edge-.005,.0014));
		cloth=mix(cloth,sea,piping(edge-.020,.00084));
		return cloth*(1.-.21*bump((edge-.017)/.0014));
	}
	if (collar) {
		float edge=collar_edge(p);
		float trim=piping(edge-.005,.00128)+piping(edge-.009,.00069);
		return mix(sea,pearl,clamp(trim,0.,1.)*smoothstep(.009,.021,p.z));
	}
	vec2 uv=vec2(p.x+.12,.793-p.y)/vec2(.24,.36);
	vec4 floss=texture(needlework,uv);
	float thread=smoothstep(.008,.044,p.z)*floss.a;
	float linen=sin(735.*p.x+119.*p.z);
	natural*=1.+.027*linen;
	return mix(natural,floss.rgb,thread);
}

void vertex(){
	rest=vec3(UV2,COLOR.b-.5);
	lining=0.;
	closure=rest.x<-.004?face.x:face.y;
	if(portrait){
		float w=smoothstep(.767,.84,rest.y);
		rest.z=bind_depth(VERTEX,rest.xy,w);
		vec2 e=rest.xy-lid_centre(rest.x);
		e.y-=.082*e.x;
		vec3 shift=younger(rest,e)*youth;
		float front=smoothstep(.029,.051,rest.z);
		vec2 q=rest.xy-vec2(-.0024,.844);
		float mouth=q.y-.074*q.x;
		float smile=face.z-.53;
		float lid=bell(e/vec2(.015,.009));
		float lip=bell(vec2((abs(q.x)-.022)/.015,mouth/.012));
		float cheek=bell(vec2((abs(q.x)-.032)/.021,(mouth-.018)/.019));
		float side=clamp(q.x*69.,-1.,1.);
		vec3 motion=vec3(.00046*face.w*lid,-(e.y+.0016)*lid*closure*.60,.00054*closure*lid);
		motion.x+=side*smile*(.0029*lip+.0007*cheek);
		motion.y+=smile*(.0053*lip+.00135*cheek);
		motion.z+=smile*.00062*cheek;
		motion.y-=.0038*voice*bell(vec2(q.x/.018,(mouth+.0076)/.008));
		shift+=motion*front;
		VERTEX+=mix(chest*shift,turn*shift,w);
		float under=bell(vec2(e.x/.015,(e.y+.009)/.005));
		float fold=smile_fold(rest);
		vec3 cheek_normal=turn*normalize(vec3(16.*rest.x,16.*(rest.y-.86),1.));
		NORMAL=normalize(mix(NORMAL,cheek_normal,youth*front*(.61*fold+.4*under)));
	} else if(skin) {
		// Move the inner crease with the bend. The smooth falloff leaves
		// the cuff and the wrist locked to their original skinned vertices.
		float along=dot(vec3(abs(rest.x)-.203,.615-rest.y,rest.z+.006),vec3(.65,.74,.21));
		if(abs(along)<.087) {
			vec3 axis=arm_axis.xyz;
			vec3 p=VERTEX-elbow.xyz;
			float t=dot(axis,p);
			float span=t<-.020 ? .042 : .082;
			float u=clamp(abs(t+.020)/span,0.,1.);
			float mask=1.-smoothstep(.06,.087,abs(along));
			float w=(1.-smoothstep(0.,1.,u))*mask;
			float dw=-sign(t+.020)*6.*u*(1.-u)/span*mask;
			float a=elbow.w*w;
			float s=sin(a);
			float c=cos(a);
			vec3 radial=p-t*axis;
			radial=radial*c+cross(axis,radial)*s;
			VERTEX=elbow.xyz+radial+axis*(t+w*arm_axis.w);
			vec3 n=NORMAL*c+cross(axis,NORMAL)*s+axis*dot(axis,NORMAL)*(1.-c);
			vec3 slope=axis*arm_axis.w+cross(axis,radial)*elbow.w;
			NORMAL=normalize(n-axis*(dw*dot(slope,n)/(1.+dw*arm_axis.w)));
		}
	} else if(cotton && youth>.0){
		if(sleeve) {
			vec3 axis=vec3(.674*sign(rest.x),-.739,0.);
			vec3 radial=rest-vec3(.108*sign(rest.x),.724,-.026);
			radial-=axis*dot(radial,axis);
			lining=(1.-smoothstep(-.005,.014,dot(arm*radial,NORMAL)))*(1.-smoothstep(.017,.057,cuff_edge(rest)));
		}
		VERTEX+=summer_cut(rest)*smoothstep(.1,.92,youth);
	}
}

vec3 youthful_color(vec3 dye){
	float x=rest.x+.002;
	float y=rest.y-.078*x;
	float side=abs(x);
	float front=smoothstep(.019,.043,rest.z);
	// Follow the silver strands of the original coiffure and retain the
	// highlights on its ridges, including the separate curls by the ears.
	float silver=1.-smoothstep(.03,.159,dye.r-dye.b);
	float forehead=smoothstep(.914,.944,y);
	float temple=smoothstep(.043,.068,side)*smoothstep(.86,.904,y);
	float back=(1.-smoothstep(-.032,.006,rest.z))*smoothstep(.793,.834,y);
	float locks=max(smoothstep(.93,.954,y),smoothstep(.044,.067,side)*smoothstep(.882,.916,y));
	locks=max(locks,smoothstep(.899,.931,y)*smoothstep(.022,.054,-x));
	float fringe=max(forehead,max(temple,smoothstep(.857,.89,y)*(1.-smoothstep(-.025,.032,rest.z))));
	float hair=max(max(locks,back),silver*smoothstep(.0,.33,fringe));
	hair=max(hair,silver*smoothstep(.866,.892,y)*smoothstep(.043,.06,side));
	vec3 black=vec3(.026,.016,.013)+dye*vec3(.193,.161,.157);
	// The orthographic skin atlas follows each vertex in its original
	// bind space. Roll, speech and eyelid animation share the same UVs.
	vec2 atlas=vec2(rest.x+.003,.870-rest.y)/.152+.5;
	vec4 tone=texture(summer_skin,atlas);
	float neck=(1.-smoothstep(.801,.823,y))*smoothstep(-.008,.014,rest.z);
	vec3 fresh=mix(dye,vec3(.72,.414,.291),.37*neck);
	fresh=mix(fresh,tone.rgb,.95*tone.a*front);
	return mix(fresh,black,hair);
}

void fragment(){
	vec3 color=texture(pigment,UV).rgb;
	if(portrait){
		vec2 orbit=rest.xy-lid_centre(rest.x);
		orbit.y-=.082*orbit.x;
		color=mix(color,youthful_color(color),youth);
		if(rest.z>.03){
			vec2 mouth=(rest.xy-vec2(-.0024,.844))*2.1;
			mouth.y-=.074*mouth.x+.004*pow(abs(mouth.x/.043),2.);
			float lip_gap=bell(vec2(mouth.x/.035,(mouth.y+.002)/(.001+.004*voice)));
			color=mix(color,vec3(.188,.044,.025),voice*lip_gap*.81);
			float lid=orbit.y+.0023-.0020*pow(abs(orbit.x/.013),2.);
			float blink=smoothstep(.39,.87,closure);
			float cap=(1.-smoothstep(.009,.016,abs(orbit.x)))*(1.-smoothstep(.005,.010,abs(lid)));
			float lash=1.-smoothstep(.0005,.00215,abs(lid));
			vec3 lid_color=mix(vec3(.726,.403,.265),vec3(.124,.051,.036),lash);
			color=mix(color,lid_color,blink*cap);
			float blush=bell(vec2((abs(rest.x)-.038)/.019,(rest.y-.865)/.017));
			color=mix(color,color*vec3(1.1,.923,.882),(.28+.31*face.z)*blush);
			float glint=bell((orbit-vec2(.0012,.0019))/vec2(.00064,.00065));
			color+=vec3(.44,.42,.36)*glint*(1.-closure);
		}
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
		vec3 summer=mix(blouse(rest),vec3(.039,.154,.231),lining);
		color=mix(color,summer,smoothstep(.19,.88,youth));
	}
	if(cotton) color*=.858+.227*texture(jersey,vec2(rest.x+rest.z*.48,rest.y)*5.6).r;
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	ALBEDO=color*(skin?.45:.72);
	EMISSION=color*(skin?vec3(.629,.615,.608):vec3(.211,.223,.249))+rim*vec3(.102,.081,.049);
	if(portrait){
		float under=(1.-smoothstep(.808,.835,rest.y))*youth;
		ALBEDO*=1.-.27*under;
		EMISSION += color*(.094+.033*youth+.035*under)+vec3(.073,.062,.042)*rim;
	}
	SPECULAR=skin ? mix(.091,.27,nail) : .143;
	ROUGHNESS=skin ? mix(.72,.45,nail) : .83;
}
