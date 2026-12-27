shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D lettering : filter_linear, repeat_disable;
uniform sampler2D crayon : source_color,filter_linear;
uniform sampler2D lime : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tooth : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float exposed;
uniform vec2 chalk_from;
uniform float awakening;
uniform float sleeping;
uniform vec2 pressure;
uniform bool face_sheet;
varying float reverse;
varying float wound;
varying vec3 pos;

float opening(float u) {
	float delta=u-pressure.x;
	float tug=pressure.y*exp(-9.*delta*delta);
	return exposed + .012*sin(8.*u+3.*exposed)+.011*cos(4.*u)-.023*u + tug;
}

// Arc length fixes the angle on an inward winding spiral. Consecutive
// layers are separated by TAU * pitch instead of sharing the same radius.
vec3 surface(vec2 uv) {
	float edge = opening(uv.x);
	float rip = sin(139.*uv.x) + .46*sin(349.*uv.x) + .23*sin(740.*uv.x);
	float top = (.005*rip+.038*exp(-94.*pow(abs(uv.x-.73),2.)))*(1.-smoothstep(0.,.082,uv.y));
	float length_up = 2.24*(edge-uv.y)-top;
	float arc = max(0.,length_up);
	float radius = .054 + .039*sqrt(max(0.,edge))+.0037*sin(8.3*uv.x);
	float pitch=.00088;
	float inner=sqrt(max(.0002,radius*radius-2.*pitch*arc));
	float theta=(radius-inner)/pitch;
	float y=1.12-2.24*edge + min(length_up,0.) + inner*sin(theta);
	float z=.009 + radius-inner*cos(theta);
	float grip=exp(-93.*(uv.x-.69)*(uv.x-.69));
	float loose=grip*(1.-cos(theta));
	y-=loose*.025;
	z+=loose*(.008+.012*sin(6.*uv.x));
	z += .005*sin(16.*uv.x+5.*uv.y)*exp(-abs(length_up)*5.4);
	return vec3(2.24*(uv.x-.5),y,z);
}
void vertex(){
	reverse = UV2.x;
	wound = 0.;
	if(face_sheet){
		vec3 p = surface(UV);
		vec3 dx = surface(UV+vec2(.00023,0.))-p;
		vec3 dy = surface(UV+vec2(0.,.00023))-p;
		vec3 n=normalize(cross(dy,dx));
		VERTEX = p + n*(.0018-.0036*UV2.x);
		NORMAL = n*(1.-2.*UV2.x);
		wound = opening(UV.x)-UV.y;
	}
	pos=VERTEX;
}

float ink(float x, float width) {
	float aa=max(fwidth(x)*.71,.001);
	return 1.-smoothstep(width-aa,width+aa,abs(x));
}

float blade(vec2 p, vec2 stem) {
	vec2 v=vec2(dot(p,stem),dot(p,vec2(-stem.y,stem.x)))/dot(stem,stem);
	return 1.-smoothstep(.865,1.06,abs(v.x)+v.y*v.y*5.7);
}

vec3 motif(vec2 uv, float grain) {
	vec2 p=uv*vec2(8.,7.);
	float col=floor(p.x);
	p.y+=.5*mod(col,2.);
	vec2 q=fract(p)-.5;
	q+=.009*(grain-.5);
	q.x*=mod(col,2.)<.5?1.:-1.;
	vec3 sage=vec3(.272,.521,.489);
	vec3 pearl=vec3(.87,.811,.596);
	vec3 ivy=vec3(.186,.383,.345);
	float stem=.049*sin(q.y*8.);
	float vine=ink(q.x-stem,.007)*(1.-smoothstep(.23,.42,q.y));
	float leaf=blade(q-vec2(.158,.16),vec2(.13,-.087));
	leaf+=blade(q-vec2(-.092,.054),vec2(-.132,-.11));
	leaf+=blade(q-vec2(.094,-.082),vec2(.147,-.082));
	vec2 flower=q-vec2(-.045,-.249);
	float theta=atan(flower.y,flower.x+.00001);
	float petals=1.-smoothstep(.102,.122,length(flower)-.031*cos(5.*theta));
	float anther=1.-smoothstep(.022,.036,length(flower));
	float arch=ink(abs(q.x)-.34+.097*cos(q.y*TAU),.005);
	float dots=ink(length(vec2(abs(q.x)-.26,q.y)),.025);
	vec3 paint=mix(sage,ivy,.55*max(vine,min(leaf,1.)));
	paint=mix(paint,pearl,.72*max(petals,max(arch*.49,dots*.64)));
	paint=mix(paint,vec3(.77,.414,.178),anther);
	float border=abs(uv.x-.5);
	float stripe=ink(border-.473,.0021)+ink(border-.482,.0008);
	return mix(paint,pearl,stripe*.92);
}

void fragment(){
	vec3 chalk = texture(lime,UV*2.37).rgb;
	float fibre=texture(tooth,UV*vec2(4.5,5.1)).r;
	float wear=texture(lime,UV*.74+vec2(.67,.5)).g;
	vec3 color;
	float contact=1.;
	if(face_sheet){
		vec3 inked = motif(UV,fibre);
		vec2 panel = (UV-vec2(.5,.451))/vec2(.745,.11);
		float frame = max(abs(panel.x)*.99,abs(panel.y)*.89);
		float border = 1.-smoothstep(.497,.506,frame);
		float rule = ink(frame-.475,.005);
		inked = mix(inked,vec3(.988,.852,.575),.91*border);
		inked = mix(inked,vec3(.328,.201,.124),rule*.69);
		inked = mix(inked,vec3(.23,.088,.049),texture(lettering,panel+.5).a*border);
		vec3 glue = vec3(.90,.766,.523) + .255*(chalk-.47);
		glue=mix(glue,(inked+vec3(.23,.16,.09))*.91,.21);
		float paste = smoothstep(.061,.162,pos.z);
		inked=mix(inked,inked*.62+vec3(.28,.24,.18),.31*wear);
		color=mix(inked,glue,clamp(.83*reverse+.53*paste,0.,1.));
		color*=.897+.125*fibre+.136*(wear-.4)+.19*(chalk.g-.45);
		float curl=exp(-abs(wound+.017)*48.);
		contact=1.-curl*.4;
		contact*=1.-.18*smoothstep(.479,.5,abs(UV.x-.5));
	} else {
		color=texture(crayon,UV).rgb*(.797+.34*chalk.g+.084*(fibre-.5));
		vec2 red = vec2(246.,683.)/1200.;
		vec2 gap = UV-red;
		vec2 shoot = (red-chalk_from);
		float u = clamp(dot(UV-chalk_from,shoot)/max(.00001,dot(shoot,shoot)),0.,1.);
		float advance = smoothstep(.0,1.16,awakening);
		float glow = 1.-smoothstep(1.16,2.6,awakening);
		vec2 track = chalk_from+shoot*u+vec2(.005,.036)*sin(PI*u);
		float track_light = exp(-308.*length(track-UV))*glow*exp(-6.*abs(advance-u));
		float glint = exp(-54.*length(gap))*glow*advance;
		float shade=1.-smoothstep(.046,.076,length(gap*vec2(.8,1.6)));
		color=mix(color,mix(vec3(.49,.38,.28),color,.22),shade*sleeping*.7);
		color+=vec3(1.,.55,.17)*(glint*1.6+.72*track_light);
		float under=opening(UV.x)-UV.y;
		contact=1.-.63*exp(-abs(under-.028)*30.)*(1.-smoothstep(.995,1.055,exposed));
		contact*=1.-.205*smoothstep(.436,.5,abs(UV.x-.5));
		color*=mix(vec3(1.,.99,.97),vec3(1.,.92,.84),smoothstep(.31,.72,wear));
	}
	vec2 n=texture(tooth,UV*3.15).rg-.5;
	NORMAL=normalize(NORMAL+vec3(.34*n,0.));
	float shaft=UV.x-.57*UV.y+.032*(wear-.5);
	float cast = smoothstep(.14,.28,shaft)*(1.-smoothstep(.68,.82,shaft));
	cast *= .22 + .78*smoothstep(.015,.078,abs(shaft-.52));
	float air=.37+.63*smoothstep(.19,.81,exposed);
	ALBEDO=color*contact;
	EMISSION=color*contact*vec3(.115,.09,.064);
	EMISSION+=color*vec3(.31,.181,.068)*cast*air;
	if(face_sheet){
		float top_light=max(.0,dot(NORMAL,normalize(vec3(.23,.72,.35))));
		float bevel=pow(1.-abs(dot(VIEW,NORMAL)),2.);
		EMISSION+=(vec3(.39,.255,.11)*top_light+vec3(.23,.17,.1)*bevel)*smoothstep(.025,.11,pos.z);
	}
	ROUGHNESS=.89;
}
void light(){
	DIFFUSE_LIGHT+=ALBEDO*ATTENUATION*LIGHT_COLOR/PI*max(0.,dot(NORMAL,LIGHT))*.61;
}
