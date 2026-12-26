shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

uniform sampler2D swimmer : source_color, filter_linear, repeat_disable;

const vec3 SILVER=vec3(.674,.944,1.);
const vec3 MOON=vec3(.281,.665,.811);
const vec3 GOLD=vec3(1.,.639,.285);
const vec3 INK=vec3(.022,.071,.147);

float glimmer(float d) {
	return exp(-d*d);
}

float line(float d,float width) {
	return 1.-smoothstep(width-.73,width+.73,abs(d));
}

float panel(vec2 q,vec2 size) {
	vec2 d=abs(q)-size;
	return max(d.x,d.y);
}

float fill(float d) {
	return 1.-smoothstep(-.75,.75,d);
}

float ripple(float u) {
	float age=time_s-.12-max(0.,u);
	return smoothstep(.085,.12,time_s)*(glimmer(age*10.)+.6*glimmer((age-.29)*17.)+.37*glimmer((age-.85)*27.));
}

// Looking up through the last landing. One lamp picks out the lintel, door and panes.
vec3 lantern(vec2 p,float t,float plaster) {
	vec2 q=p-vec2(2.,18.);
	float lit=.39+.39*smoothstep(.65,1.85,t)+.23*ripple(1.45);
	vec3 col=vec3(.084,.19,.294)+.096*plaster;
	float frame=panel(q,vec2(22.,33.));
	col*=1.-.79*fill(frame);
	col+=vec3(.48,.373,.199)*line(frame,1.4);
	col+=GOLD*.58*line(panel(q,vec2(18.,29.)),.77);
	col+=GOLD*.75*line(panel(q+vec2(0.,22.),vec2(16.,5.5)),.79);
	col+=GOLD*.48*line(panel(q-vec2(0.,6.5),vec2(13.,18.5)),.65);
	col+=GOLD*fill(length(q-vec2(14.,8.))-1.72);
	vec2 lamp=q+vec2(0.,48.);
	float shine=glimmer(length(lamp)*.026);
	col+=GOLD*shine*lit;
	col+=GOLD*lit*glimmer(length(lamp)*.079);
	col+=vec3(1.,.922,.629)*fill(panel(lamp,vec2(4.7,5.2)));
	col*=1.-.6*line(panel(lamp,vec2(6.2,7.)),.65);
	col*=1.-.75*fill(panel(lamp+vec2(0.,8.6),vec2(9.,1.5)));
	col+=GOLD*lit*.26*glimmer(lamp.x*.036)*smoothstep(-10.,52.,lamp.y);
	return col;
}

// The ribs, windows and return of the stair share the same logarithmic projection.
// s is unwrapped angle along the inner stringer, z the distance across the flight.
vec3 stairwell(vec2 q,float t,float plaster) {
	vec2 ray=q/vec2(1.29,.889);
	float r=max(.01,length(ray));
	float angle=atan(ray.y,ray.x+.0001);
	float pitch=1.146;
	float rate=pitch/TAU;
	float base=2.41-angle;
	float depth=log(r/612.)+base*rate;
	float lap=floor(depth/pitch);
	float s=base-lap*TAU;
	float z=depth-pitch*lap;
	float psize=clamp(1.8/r,.0018,.027);
	float beam=clamp(.55+.47*sin(angle+1.54),0.,1.);
	float lit=.19+.38*beam+.17*plaster;
	float call=.22+.089*s;
	float echo=ripple(call);
	float arrived=smoothstep(-.38,.09,t-call);
	float rim=(.29+.51*arrived+.77*echo);
	float dusk=glimmer((z-.63)*4.9);
	vec3 col=INK+vec3(.063,.162,.198)*(lit+plaster*.34);
	col+=vec3(.053,.127,.165)*dusk;
	float cells=s*1.961+.326;
	float unit=floor(cells);
	float slot=fract(cells)-.5;
	float patina=speck(vec2(unit,.91));
	// Vaulted plaster bays. The light travels round the ribs and catches the returns.
	float arch=(z-.556)*2.26;
	float curve=slot+.219*arch-.105*sin(PI*arch);
	float rib=(.5-abs(fract(curve+.5)-.5))*.51*r;
	float wall=smoothstep(.19,.39,z);

	float flank=1.-smoothstep(.27,.49,abs(curve));
	col*=.66+.34*flank;
	col+=vec3(.023,.081,.099)*smoothstep(.39,.67,z)*flank;
	col+=MOON*glimmer((rib-4.)*.039)*wall*.296*rim;
	col+=SILVER*wall*(.28*line(rib,.00263*r)+.142*line(rib-r*.017,.0018*r))*rim;
	col*=1.-.41*line(rib-.031*r,.009*r)*wall;
	float x=slot*.51+.028*(z-.7);
	vec2 casement=vec2(x,(z-.745)*.98)*r;
	float door=step(.58,patina);
	float open=step(.259,patina);
	float w=(.073+.022*door)*r;
	float h=(.108+.061*door)*r;
	casement.y-=door*.058*r;
	float border=panel(casement,vec2(w,h));
	if(border<.048*r) {
		float glow=glimmer(border/max(3.,.027*r));
		vec3 shell=INK+vec3(.069,.164,.221)*lit;
		shell*=1.-.33*fill(border);
		float glass=panel(casement,vec2(w-.009*r,h-.014*r));
		float lamp=step(.821,patina)*(.81+.19*echo);
		vec3 tint=mix(vec3(.139,.341,.404),vec3(.931,.596,.253),lamp);
		vec3 pane=tint*(.41+lamp*.43+.12*plaster);
		float shade=step(.43,patina)*smoothstep(-.62,-.24,casement.y/h);
		shell=mix(shell,pane,fill(glass)*(.81-.64*shade));
		float divider=max(line(casement.y+h*.48,.004*r),line(casement.x,.003*r));
		divider=max(divider,line(casement.y-.65*h,.0031*r)*door);
		shell=mix(shell,INK,divider*fill(border));
		shell+=tint*glow*.155;
		shell+=SILVER*(.26*line(border,.003*r)+.11*line(border-.014*r,.002*r))*rim;
		float shutter=panel(vec2(abs(casement.x)-w-.018*r,casement.y),vec2(.014*r,h+.008*r));
		shell+=MOON*(line(shutter,.0021*r)+.18*fill(shutter))*.32*open*rim;
		col=mix(col,shell,1.-smoothstep(.033*r,.048*r,border));
	}
	// Stone steps, underside, and a narrow chamfer. Each step has its own nosing.
	float stair=s*15.9155;
	float step_id=floor(stair);
	float u=fract(stair);
	float tooth=(u-.5)*.021;
	float face=z+.006-tooth;
	float grainy=plaster*.23+speck(vec2(step_id,5.))*.056;
	float edge=(min(u,1.-u)*.06283)*r;
	float lamp=step(.83,patina);
	float reflected=.47*lamp*glimmer((slot+.08)*5.);
	if(z<.35) {
		float cov=1.-smoothstep(.246-psize,.246+psize,z-tooth);
		float light=.34+.47*u+.19*beam+grainy+.36*echo;
		vec3 slab=vec3(.126,.302,.429)*light;
		slab*=.74+.26*smoothstep(.068,.148,z);
		slab*=.59+.41*smoothstep(.18,.232,z);
		slab+=vec3(.428,.412,.289)*reflected;
		slab*=1.-.63*line(edge,.0037*r);
		slab+=MOON*line(edge-.0044*r,.0021*r)*rim*.61;
		slab+=SILVER*(.47*line((z-tooth-.237)*r,.002*r)+.34*line((z-.076)*r,.004*r))*rim;
		slab+=MOON*.24*rim*glimmer((z-.226)*49.);
		float ledge=face-.048;
		vec3 riser=vec3(.07,.175,.237)*(.71+plaster*.27+u*.235)+MOON*echo*.218;
		riser+=MOON*line((face-.019)*r,.0035*r)*.648*rim;
		riser+=SILVER*line((face-.011)*r,.0019*r)*.74*rim;
		slab=mix(slab,riser,fill(ledge*r));
		col=mix(col,slab,cov);
		col*=1.-.49*glimmer((z-.259-tooth)*58.);
	}
	col+=vec3(.048,.161,.201)*echo*glimmer((z-.12)*3.);
	// At the lip of a turn the railing belongs to the nearer flight.
	float guard=z-pitch;
	float wave=ripple(call-TAU*.089);
	float shine=.46+.35*smoothstep(-.22,.08,t-call+TAU*.089)+.89*wave;
	if(guard>-.31) {
		float shaft=stair-100.+guard*.412;
		float foot=round(shaft);
		float xpost=(shaft-foot)*r*.06283;
		float major=1.-step(.1,abs(mod(foot,5.)));
		float post=.0047*r+.0034*r*major;
		float spindle=line(xpost,post)*smoothstep(-.25,-.236,guard);
		float cap=line(xpost,post*1.63)*max(line((guard+.03)*r,.009*r),line((guard+.193)*r,.0061*r));
		spindle=max(cap,spindle);
		float highlight=line(xpost+post*.49,.0021*r);
		float strut=abs(shaft-foot)*.18;
		float brace=line((guard+.18-strut)*r,.002*r)*smoothstep(-.18,-.17,guard)*major;
		col=mix(col,vec3(.06,.154,.184)+SILVER*highlight*.64*shine,max(brace,spindle));
		float top=(guard+.233)*r;
		float lower=(guard+.195)*r;
		float leg=(guard+.02)*r;
		float bars=max(line(top,.011*r),max(line(lower,.0034*r),line(leg,.005*r)));
		col=mix(col,vec3(.051,.163,.229),bars);
		col+=SILVER*(line(top+.007*r,.00369*r)+.33*line(lower,.002*r)+.46*line(leg,.003*r))*shine;
		col+=MOON*(.24+.67*wave)*glimmer((guard+.241)*31.);
		col+=MOON*wave*glimmer((guard+.113)*8.)*.27;
	}
	float depth_haze=1.-smoothstep(61.,370.,r);
	col+=vec3(.076,.125,.157)*depth_haze;
	col+=GOLD*glimmer(r*.0094)*(.47+.24*smoothstep(.82,1.64,t));
	if(r<78.) {
		vec3 room=lantern(q,t,plaster);
		col=mix(room,col,smoothstep(49.,68.,r));
	}
	float seal=line(r-56.,1.)+.41*line(r-61.,.6);
	col+=seal*GOLD*.64;
	return col;
}

float rail_y(float x) {
	return 698.-.177*(x-800.)+.000038*(x-800.)*(x-800.);
}

vec3 iron(vec3 c,vec2 p,float patina) {
	float x=p.x;
	float y=p.y-rail_y(x);
	float width=max(14.,43.-.016*(x-800.));
	float path=.12+.000863*abs(x-284.);
	float wave=ripple(path-.12);
	float arrival=smoothstep(-.12,.17,time_s-path);
	float pulse=(.24+.39*arrival+.82*wave);
	float z=y/width;
	float uprights=-log(max(.16,1.-.000296*(x-800.)))*19.3;
	float cell=round(uprights);
	float post=(uprights-cell)*175.*(width/43.);
	float block=step(.1,abs(mod(cell,4.)));
	float radius=width*(.474-.227*block);
	if(z>0.) {
		float collar=max(line(y-width*1.45,.27*width),line(y-width*1.9,.088*width));
		float bar=line(post,radius*(1.+.39*collar));
		vec3 dark=vec3(.027,.074,.124);
		vec3 metal=dark+MOON*glimmer((post/radius+.61)*6.)*(.24+.22*wave);
		metal+=MOON*line(post+radius*.9,1.4)*.298;
		metal+=MOON*glimmer((z-1.78)*13.)*.264;
		metal*=.35+.65*smoothstep(.7,2.4,z);
		metal+=.093*patina+.035*collar;
		c=mix(c,metal,bar);
	}
	float cast=glimmer((z-.52)*.59);
	c*=1.-.557*cast;
	vec3 rod=vec3(.031,.068,.093)+vec3(.048,.127,.183)*glimmer((z+.41)*2.3);
	rod+=vec3(.066,.153,.179)*glimmer((z-.65)*4.);
	float joint=abs(post+width*1.05);
	float collar=line(joint-width*.103,2.3)*(1.-step(.1,mod(cell-1.,4.)));
	rod+=vec3(.289,.283,.208)*collar;
	float nick=grain(vec2(x*.034,z*3.8))+.43*grain(p*.179)+patina*.62;
	float oxidized=smoothstep(.844,1.08,nick);
	rod=mix(rod,vec3(.425,.282,.171),oxidized*.78);
	rod+=SILVER*glimmer((z+.713+.031*patina)*12.)*(.31+wave*.59+.22*patina);
	rod+=MOON*glimmer((z+.71)*3.6)*pulse*.47;
	rod+=MOON*glimmer((z+.97)*36.)*pulse*.76;
	rod+=.081*patina;
	c=mix(c,rod,line(y,width));
	c+=SILVER*line(y+width,1.29)*pulse;
	c+=MOON*glimmer((z+1.)*2.29)*(.193+.61*wave);
	// A silver front leaves the handrail, followed by two quieter returns.
	vec2 src=vec2(284.,rail_y(284.)-51.);
	float dist=length(turn(p-src,.24)*vec2(.76,1.31));
	float age=time_s-.12;
	for(int j=0;j<3;j++) {
		float u=age-float(j)*.133;
		float r=u*389.;
		float fade=(1.-smoothstep(.02,.93,u))*smoothstep(-.02,.04,u);
		c+=SILVER*fade*(.57*line(dist-r,1.17)+.19*glimmer((dist-r)*.077));
	}
	return c;
}

// The small red fish rides the first knock. Its tail and fins use the in-game pose.
vec2 flight(float t) {
	float leap=max(t-.12,0.);
	float x=197.+342.*t+35.*sin(t*2.3);
	float y=627.-206.*(1.-exp(-leap*3.79))-47.*t;
	y+=22.*sin(4.96*t)-114.*smoothstep(1.38,2.19,t);
	return vec2(x,y);
}

vec3 minnow(vec3 c,vec2 p,float t) {
	vec2 fish=flight(t);
	vec2 swim=flight(t+.044)-flight(t-.044);
	float heading=atan(swim.y,swim.x)+.083*cos(8.15*t);
	float zoom=1.42-.267*t;
	vec2 b=turn(p-fish,-heading)/zoom;
	if(p.x-fish.x<94. && p.x-fish.x> -358. && abs(p.y-fish.y)<304.) {
		for(int j=0;j<16;j++) {
			float f=float(j);
			float age=fract(f*.3158+t*.92);
			vec2 trail=flight(t-age*.59-.078);
			trail.x-=32.+17.*cos(f*11.81);
			trail.y+=(11.+57.*age)*sin(6.98*f)-18.*age;
			float d=length(p-trail);
			float a=1.-smoothstep(.04,.91,age);
			float radius=.8+3.92*speck(vec2(f,8.17));
			c+=SILVER*a*(.67*line(d-radius,.68)+.24*glimmer(d*.123));
		}
		c+=GOLD*glimmer(length(b*vec2(.012,.024)))*.143;
		if(abs(b.x)<60. && abs(b.y)<30.) {
			vec2 uv=b/vec2(120.,180.)+vec2(.5,5./6.);
			vec4 pigment=texture(swimmer,uv);
			c=c*(1.-pigment.a)+pigment.rgb*vec3(.951,.913,.899)+vec3(.023,.046,.078)*pigment.a;
		}
	}
	return c;
}

vec3 silver_letters(vec3 c,vec2 p) {
	for(int i=0;i<10;i++) {
		float x=i<2 ? 291.+float(i)*51. : 449.+float(i-2)*112.;
		vec2 pivot=vec2(x,rail_y(x)-121.+(x-800.)*.014);
		vec2 b=turn(p-pivot,.138-.000058*(x-800.));
		float size=i<2 ? 45. : 93.;
		float elapsed=time_s-(.12+.00084*(x-291.));
		if(max(abs(b.x),abs(b.y))<.739*size && elapsed>-.11) {
			float stroke=glyph(b,i,size);
			float grow=smoothstep(-.09,.133,elapsed-.18*b.x/size);
			float d=clamp(elapsed*2.96,0.,1.);
			vec2 spread=vec2(1.42+13.*d,0.);
			float halo=max(glyph(b+spread,i,size),glyph(b-spread,i,size));
			halo=max(halo,max(glyph(b+spread.yx,i,size),glyph(b-spread.yx,i,size)));
			float flash=1.-smoothstep(.035,.241,elapsed);
			c+=SILVER*halo*grow*.37*flash;
			c=mix(c,mix(vec3(.86,.981,1.),vec3(.587,.839,.913),smoothstep(-.16,.51,b.y/size))+SILVER*glimmer(elapsed*7.)*.32,stroke*grow);
		}
	}
	return c;
}

void fragment() {
	vec2 p=page(UV);
	float t=time_s;
	float glide=exp(-2.31*(t+.35));
	vec2 at=vec2(1045.-174.*glide+17.*t,241.+143.*glide-8.*t);
	vec2 q=turn((p-at)*(.977+.266*glide-.037*t),.24*glide-.069*t);
	float plaster=texture(surface,q/501.).r-.61;
	plaster+=.16*(grain(q*.061)-.5)+.12*(grain(q*.23)-.5);
	vec3 col=stairwell(q,t,plaster);
	float y=rail_y(p.x);
	float depth=glimmer((p.y-y+88.)*.0053);
	col=mix(col,INK*.742,.798*depth);
	col*=1.-.38*smoothstep(519.,1047.,length(p-vec2(853.,406.)));
	col*=1.+.68*plaster;
	col=iron(col,p,texture(surface,p/452.).r-.61);
	col=minnow(col,p,t);
	col=silver_letters(col,p);
	COLOR=print_page(col,p);
}
