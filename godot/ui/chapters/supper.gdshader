shader_type canvas_item;
render_mode unshaded;
#include "res://ui/chapters/ink.gdshaderinc"

// An ellipse for each waterline. The far wall of the bowl carries the inscription.
float stroke(float d, float r) {
	return 1.0-smoothstep(r-.68,r+.68,abs(d));
}

float glow(float x) {
	return exp(-x*x);
}

float oval(vec2 p, vec2 radius) {
	return (length(p/radius)-1.0)*radius.y;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

// Alternate the two bends of a vine. Broken outlines let the white slip show through.
float spray(vec2 q) {
	float s=q.x/94.;
	float vine=stroke(q.y-17.*sin(s*PI),1.85);
	float i=floor(s);
	vec2 b=vec2((fract(s)-.5)*94.,q.y*cos(PI*i));
	vec2 l=turn(vec2(abs(b.x)-31.,b.y+3.),-.75);
	float leaves=1.-smoothstep(7.,8.6,abs(l.x+.17*l.y)+.028*l.y*l.y);
	leaves*=.64+.36*smoothstep(-.5,1.5,abs(l.x+.18*l.y));
	vec2 f=b-vec2(0.,7.);
	float a=atan(f.y,f.x+.0001)+.53*i;
	float d=length(f);
	float petals=d-16.-4.1*cos(6.*a);
	float flower=max(stroke(petals,1.25),.8*stroke(petals+7.5,3.1));
	flower=max(flower,stroke(d-1.,2.3));
	return max(flower,max(leaves,vine*smoothstep(18.,20.,d)));
}

float china_text(vec2 q) {
	float result=0.;
	for(int i=0;i<10;i++){
		float arc=i<2 ? (float(i)-.5)*.072 : (float(i)-5.5)*.154;
		vec2 span=i<2 ? vec2(701.,347.) : vec2(704.,277.);
		vec2 center=vec2(sin(arc),-cos(arc))*span;
		float em=i<2 ? 38. : 87.;
		vec2 cell=turn(q-center,-.81*atan(span.y*sin(arc),span.x*cos(arc)));
		if(max(abs(cell.x),abs(cell.y))<em*.68) {
			float wet=time_s-(i<2 ? -.08 : .057+.096*float(i-2));
			float wash=smoothstep(.01,.32,wet-.11*cell.x/em-.052*cell.y/em);
			result=max(result,glyph(cell,i,em)*wash);
		}
	}
	return result;
}

vec3 porcelain(vec2 q, float lip, float fluid, float brush) {
	vec2 n=q/vec2(768.,406.);
	float angle=atan(n.x,-n.y+.00001);
	float ink_bleed=.83*brush+.33*sin(68.*angle);
	float track=lip+ink_bleed;
	float deep=clamp((-lip-11.)/max(15.,fluid-lip-11.),0.,1.);
	float shade=smoothstep(-.98,.91,n.x-.24*n.y);
	vec3 cream=mix(vec3(.67,.803,.845),vec3(1.,.972,.838),shade);
	cream+=vec3(.09,.064,.034)*glow((n.x+.26)*2.);
	cream*=1.-.18*deep*deep;
	cream+=.05*brush;
	vec3 blue=mix(vec3(.013,.144,.349),vec3(.104,.364,.557),.43+.32*sin(angle*34.+lip*.073)+.41*brush);
	float lines=max(stroke(track+17.,4.1),stroke(track+28.,1.28));
	lines=max(lines,stroke(fluid-8.+ink_bleed,1.95));
	float wreath=smoothstep(.839,.936,abs(angle))*(1.-smoothstep(1.72,2.03,abs(angle)));
	wreath*=smoothstep(29.,38.,-lip)*smoothstep(12.,22.,fluid);
	vec2 floral=vec2(angle*586.,(.589-deep)*150.);
	floral.y*=clamp((fluid-lip-17.)/103.,.71,1.);
	lines=max(lines,spray(floral)*wreath);
	float bud=abs(angle)*689.;
	lines=max(lines,(stroke((lip+58.)-.55*sin(bud*.062),.99)+stroke(length(vec2(bud-90.,lip+58.)),2.65))*smoothstep(80.,102.,bud)*(1.-smoothstep(285.,355.,bud)));
	float name=china_text(q);
	vec3 color=mix(cream,blue,clamp(lines,0.,1.));
	color=mix(color,blue*vec3(.69,.73,.85),name);
	float sheen=.085*glow((n.x+.59+deep*.09)*11.)+.092*glow((n.x-.693-deep*.042)*14.);
	color+=vec3(.89,.99,1.)*sheen;
	color+=vec3(.25,.21,.12)*glow((lip+7.)*.48);
	color=mix(color,vec3(.97,.665,.297),.91*stroke(track+2.4,1.55));
	color+=vec3(.31,.27,.15)*glow((lip+1.)*.93);
	color*=1.-.15*glow(fluid*.084);
	return color;
}

vec3 table(vec2 q,float lip,float brush) {
	vec2 wood=turn(q,.32);
	vec3 tex=texture(surface,wood/vec2(1230.,964.)).rgb;
	float slit=wood.x+.31*wood.y;
	float window=smoothstep(-100.,-65.,slit)-smoothstep(410.,440.,slit)+smoothstep(472.,507.,slit);
	vec3 c=tex*mix(vec3(.67,.62,.66),vec3(1.71,1.32,.87),window);
	c+=vec3(.13,.04,.007)*window;
	float shadow=oval(q-vec2(-86.,316.),vec2(818.,384.));
	c*=.54+.46*smoothstep(-50.,84.,shadow);
	// A folded striped tea towel peeks out from under the near left side.
	vec2 cloth=turn(q-vec2(-670.,240.),.38);
	float fold=cloth.x+.09*cloth.y-12.*sin(.014*cloth.y);
	if(fold<0.) {
		vec3 weave=vec3(.754,.715,.597);
		weave=mix(weave,vec3(.59,.218,.146),max(stroke(fold+37.,6.),stroke(fold+59.,2.2)));
		weave*=.76+.13*sin(fold*.061)+.058*sin(fold*.023)+brush*.08+.031*cos(cloth.x*2.)*cos(cloth.y*2.);
		c=mix(c,weave*(.54+.46*smoothstep(-50.,84.,shadow)),1.-smoothstep(-1.2,0.,fold));
	}
	float edge=oval(q-vec2(0.,42.),vec2(767.,403.));
	float belly=oval(q-vec2(0.,156.),vec2(741.,431.));
	float side=min(belly,min(edge,lip));
	if(side<1. && q.y>0.) {
		float height=lip/max(.26,q.y/406.);
		float bands=max(stroke(height-15.,3.8),stroke(height-25.,1.4));
		bands=max(bands,spray(vec2(atan(q.x,q.y*1.89)*835.,height-66.)));
		vec3 skin=mix(vec3(.72,.768,.797),vec3(.049,.213,.409),bands);
		skin*=mix(vec3(.37,.45,.61),vec3(1.22,1.15,.94),smoothstep(-753.,692.,q.x));
		skin*=.59+.41*glow(height*.009);
		skin+=.062*brush+.085*glow((q.x-407.)*.009);
		c=mix(c,skin,1.-smoothstep(-1.,1.,side));
	}
	return c;
}

// A pair of cambered linen sails, ochre reef band, iron stays and a little cabin.
vec3 cutter(vec3 c,vec2 b,float t,float brush) {
	if(abs(b.x)<143. && b.y<10. && b.y>-283.) {
		vec3 charcoal=vec3(.157,.147,.204);
		float deck=-27.-11.*pow(abs(b.x*.008),2.)-b.x*.024;
		float beam=abs(b.x-2.)-103.+.52*b.y;
		float side=1.-smoothstep(-.8,.8,max(beam,max(deck-b.y,b.y-3.)));
		vec3 paint=mix(vec3(.065,.186,.255),vec3(.648,.193,.114),1.-smoothstep(17.,19.,b.y-deck));
		paint=mix(paint,vec3(1.,.807,.502),stroke(b.y-deck-5.,4.2));
		paint=mix(paint,charcoal,stroke(b.y-deck,1.4));
		c=mix(c,paint,side);
		float cord=min(segment(b,vec2(-105.,-31.),vec2(0.,-248.)),segment(b,vec2(0.,-229.),vec2(119.,-37.)));
		c=mix(c,charcoal,stroke(cord,.79));
		c=mix(c,charcoal,stroke(segment(b,vec2(0.,-27.),vec2(0.,-255.)),2.33));
		c=mix(c,vec3(.48,.235,.122),stroke(segment(b,vec2(-98.,-55.),vec2(1.,-55.)),1.91));
		float prow=min(segment(b,vec2(116.,-37.),vec2(113.,-48.)),segment(b,vec2(113.,-48.),vec2(83.,-42.)));
		prow=min(prow,segment(b,vec2(83.,-42.),vec2(83.,-33.)));
		prow=min(prow,segment(b,vec2(99.,-45.),vec2(99.,-36.)));
		c=mix(c,charcoal,stroke(prow,.68));
		float cabin=max(abs(b.x+41.)-31.,abs(b.y+39.)-11.);
		c=mix(c,vec3(.813,.432,.209),1.-smoothstep(-.7,.7,cabin));
		float glass=max(abs(mod(b.x+68.,18.)-9.)-5.5,abs(b.y+40.)-4.3);
		c=mix(c,charcoal,(1.-smoothstep(-.7,.7,glass))*step(abs(b.x+41.),25.));
		c=mix(c,vec3(1.,.89,.637),stroke(segment(b,vec2(-76.,-50.),vec2(-9.,-50.)),2.36));
		float wheel=length(b+vec2(87.,29.));
		c=mix(c,vec3(.934,.359,.222),stroke(wheel-7.,2.3));
		c=mix(c,vec3(1.,.957,.858),stroke(wheel-7.,2.3)*stroke(abs(b.x+87.)-5.,1.3));
		float right=step(0.,b.x);
		float bottom=mix(56.,44.+.091*b.x,right);
		float v=(-b.y-bottom)/mix(183.,169.,right);
		float width=mix(93.,107.,right)*(1.-v);
		float belly=sin(clamp(v,0.,1.)*PI);
		float x=abs(b.x)-4.-belly*mix(-3.,6.,right);
		float sail=max(max(-x,x-width-belly*(4.+3.*sin(t*4.+v*3.))),max(-v,v-1.)*181.);
		float u=x/max(width,1.);
		vec3 cloth=mix(vec3(.989,.811,.565),vec3(1.,.974,.841),right);
		cloth=mix(cloth,mix(vec3(.843,.226,.116),vec3(.98,.498,.165),right),stroke(176.*(v-.186),7.5));
		cloth*=.926+.105*sin(PI*u+.51*right)+.024*brush-.03*stroke(mod(v*180.,23.)-1.,.8);
		cloth=mix(cloth,vec3(1.,.953,.709),.62*stroke(sail+2.,1.35));
		c=mix(c,cloth,1.-smoothstep(-.67,.67,sail));
		float flag=max(abs(b.y+247.+.165*b.x+3.*sin(.14*b.x-8.*t))-7.6-.165*b.x,abs(b.x+22.)-22.);
		c=mix(c,vec3(.901,.232,.105),1.-smoothstep(-.74,.74,flag));
	}
	return c;
}

// The breakwater and its striped beacon appear in the curved far reflection.
vec3 breakwater(vec3 c,vec2 p,float t,float brush) {
	vec3 blue=vec3(.166,.211,.285);
	float shore=p.y+6.-.083*max(0.,p.x-37.)+1.8*brush;
	if(shore> -1.) {
		c=mix(c,blue+.038*brush,smoothstep(-1.,1.,shore));
		c+=vec3(.375,.254,.171)*glow(shore*.81);
	}
	float roof=abs(p.x)+1.53*abs(p.y+43.);
	float tower=max(abs(p.x)-7.9-.08*p.y,abs(p.y+20.)-14.);
	float light=length(p+vec2(0.,39.));
	vec3 stone=mix(vec3(.934,.799,.612),vec3(.704,.236,.154),stroke(p.y+23.,3.3));
	stone*=.83+.172*sin(p.x*.39);
	c=mix(c,stone,1.-smoothstep(-.77,.77,tower));
	c=mix(c,blue,stroke(max(abs(p.x)-5.8,abs(p.y+38.)-3.6),.84));
	c=mix(c,vec3(.58,.263,.188),1.-smoothstep(5.8,7.,roof));
	c=mix(c,blue,stroke(segment(p,vec2(-8.,-34.),vec2(8.,-34.)),1.18));
	c=mix(c,blue,stroke(segment(p,vec2(1.,-15.),vec2(1.,-9.)),1.3));
	float lit=.69+.28*cos(4.*t);
	c+=vec3(1.,.64,.268)*lit*(glow(light*.097)+glow(light*.253));
	return c;
}

vec3 coast(vec2 q,float t,float brush) {
	// The horizon turns independently from the pot, as in the curved spoon.
	vec2 v=turn(q-vec2(0.,66.),.061*exp(-2.7*(t+.33))-.011*sin(1.7*t));
	v.y+=.000061*v.x*v.x;
	float sx=197.+58.*sin(t*.92-.82);
	vec2 sun=vec2(v.x-sx,v.y+66.-t*7.);
	float dist=length(sun);
	float mist=grain((v+vec2(45.*t,0.))/vec2(153.,18.));
	float cloud=grain(v/vec2(94.,8.7)+vec2(.47*t,.037*t))-.5;
	float west=glow((v.x-sx)*.0024);
	vec3 sky=mix(vec3(.961,.457,.311),vec3(.492,.565,.699),smoothstep(62.,270.,-v.y));
	sky=mix(sky,vec3(1.,.76,.358),glow(v.y*.014)*.87);
	sky+=vec3(.227,.182,.035)*west;
	sky+=vec3(.183,.157,.106)*smoothstep(.61,.8,mist+.39*cloud+.048*brush);
	sky+=vec3(.066,.03,.017)*cloud;
	sky+=vec3(.284,.222,.077)*glow(dist*.0085);
	sky=mix(sky,vec3(1.,.991,.789),1.-smoothstep(67.,69.,dist+brush));
	sky+=vec3(.1,.05,.005)*glow((dist-70.)*.16);
	float shore=grain(vec2(v.x*.0085,7.))+.39*grain(vec2(v.x*.021,1.))+.112*grain(vec2(v.x*.122,1.));
	float range=smoothstep(116.,636.,abs(v.x-125.));
	float high=v.y-5.+range*(109.*shore+19.*sin(v.x*.011));
	float low=v.y-12.+range*(73.*shore+23.*cos(v.x*.023));
	sky=mix(sky,vec3(.545,.341,.357)+.094*west+.015*brush,smoothstep(-.8,.8,high)*.77);
	sky=mix(sky,vec3(.202,.284,.355)+.048*shore+.021*brush,smoothstep(-.8,.8,low));
	if(v.x< -354. && v.y> -67. && v.y<5.) {
		sky=breakwater(sky,v+vec2(484.,0.),t,brush);
	}
	for(int j=0;j<4;j++){
		float k=float(j);
		vec2 f=(v-vec2(-32.+k*61.-47.*t,-113.-41.*sin(2.5*k+t*.4)))/(1.-.136*k);
		float wing=abs(f.x);
		float gull=max(wing-15.,abs(f.y+(5.+3.*sin(6.*t+1.8*k))*sin(wing*.151))-.113*(15.-wing));
		sky=mix(sky,vec3(.267,.211,.241),1.-smoothstep(-.69,.69,gull));
	}
	float h=v.y;
	float depth=smoothstep(0.,277.,h);
	float d=max(0.,h);
	vec2 plane=vec2(v.x/(1.+d*.004),124.*log(1.+d*.021));
	float swell=grain(plane/vec2(65.,9.)+vec2(-.29*air_s,.67*air_s));
	float ripple=grain((plane+vec2(7.*air_s,-23.*air_s))/vec2(22.,3.8))-.5;
	float water=swell+.57*ripple;
	vec3 sea=mix(vec3(.202,.546,.592),vec3(.041,.198,.306),.82*depth);
	sea+=vec3(.066,.236,.198)*(water-.34);
	sea=mix(sea,vec3(.964,.547,.323),.83*glow(h*.017)+.11);
	float reflec=glow((sun.x+73.*ripple+35.*(swell-.5))/(84.+.31*d));
	float shine=smoothstep(.54,.8,water+.123*cloud);
	sea=mix(sea,vec3(1.,.614,.221),(.42+.39*swell)*reflec);
	sea+=vec3(.764,.603,.318)*shine*reflec+vec3(.096,.152,.122)*shine;
	sea+=vec3(.37,.379,.235)*reflec*stroke(water*19.-8.,1.);
	vec3 c=mix(sky,sea,smoothstep(-1.,1.,h+ripple*4.));
	float strike=t-.42;
	float bx=-394.+195.*t+18.*sin(1.71*t);
	float landing=12.*exp(-5.*abs(strike))*cos(12.*strike);
	float by=102.+13.*sin(2.13*t)+landing;
	vec2 boat=turn(v-vec2(bx,by),.067*sin(t*3.3)-.146*glow(strike*7.));
	vec2 mirror=boat+vec2(43.*ripple+11.*(swell-.5),ripple*21.);
	float shade=glow(mirror.x*.008)*glow(mirror.y*.024);
	c*=1.-.59*shade;
	float linen=(1.-smoothstep(80.,96.,abs(mirror.x)+mirror.y*.435))*smoothstep(5.,28.,mirror.y)*(1.-smoothstep(116.,192.,mirror.y));
	c=mix(c,vec3(.98,.692,.479),linen*(.12+.43*water));
	float tail=abs(boat.y+boat.x*.086+ripple*11.)-.03*abs(boat.x);
	float trail=stroke(tail,3.)*smoothstep(-367.,-127.,boat.x)*(1.-smoothstep(-113.,-59.,boat.x));
	c+=vec3(.66,.75,.661)*trail*(.29+.53*water);
	c=cutter(c,boat,t,brush);
	float foam=stroke(boat.y-1.+ripple*12.+3.*sin(boat.x*.075+t*3.1),2.8)*(1.-smoothstep(83.,142.,abs(boat.x)));
	c+=vec3(.867,.842,.651)*foam*(.68+.2*swell);
	if(boat.x>90. && boat.x<239. && boat.y>-71. && boat.y<1. && strike>0. && strike<.921) {
		for(int i=0;i<14;i++){
			float k=float(i);
			float fire=fract(k*.31);
			float age=strike;
			vec2 drop=boat-vec2(105.+age*(21.+118.*fire),-4.-age*(79.+170.*fract(k*.414))+295.*age*age);
			c+=vec3(.94,.888,.671)*stroke(length(drop),1.4+2.1*fire)*(1.-smoothstep(-8.,2.,boat.y));
		}
	}
	return c+.024*brush;
}

vec3 bamboo(vec3 c,vec2 q,float t,float side) {
	vec2 a=vec2(230.+side*68.,-6.+side*27.)+vec2(750.,-260.)*(1.-smoothstep(.78,2.15,t));
	vec2 p=turn(q-a,.32-.051*side+.047*sin(2.3*t));
	float tip=length(vec2(min(0.,p.x),p.y));
	float radius=8.8+.013*max(0.,p.x);
	float s=tip-radius;
	float fiber=grain(p/vec2(81.,2.7));
	vec3 wood=mix(vec3(.315,.101,.066),vec3(.959,.552,.221),.55-.39*p.y/radius+.19*fiber);
	wood+=vec3(.445,.274,.109)*glow((p.y/radius+.64)*7.);
	wood*=.78+.22*smoothstep(-9.,18.,p.x);
	wood*=1.-.28*stroke(mod(p.x-19.,13.)-6.,1.7)*smoothstep(78.,107.,p.x)*(1.-smoothstep(150.,162.,p.x));
	c*=1.-.177*glow((p.y-32.)/30.)*smoothstep(-51.,27.,p.x);
	return mix(c,wood,1.-smoothstep(-.89,.88,s));
}

void fragment() {
	vec2 p=page(UV);
	float t=time_s;
	float move=exp(-2.45*(t+.35));
	vec2 q=(p-vec2(800.,432.))*(1.+.17*move-.024*t)+vec2(-89.*move+13.*t,56.*move-8.*t);
	q=turn(q,.053*move-.015*t);
	float brush=grain(q*.044)+.57*grain(q*.19)-.785;
	float lip=oval(q,vec2(768.,406.));
	float fluid=oval(q-vec2(0.,90.),vec2(662.,287.));
	vec3 col=vec3(0.);
	if(lip>-1.1) {
		col=table(q,lip,brush);
	}
	if(lip<1.1 && fluid>-1.1) {
		vec3 clay=porcelain(q,lip,fluid,brush);
		col=lip<-1.1 ? clay : mix(clay,col,smoothstep(-1.1,1.1,lip));
	}
	if(fluid<1.1) {
		vec3 sea=coast(q,t,brush);
		sea*=1.-.5*glow(fluid*.045);
		sea+=vec3(.784,.554,.231)*glow((fluid+5.)*.47)*(.71+.29*sin(q.x*.026));
		sea+=vec3(.593,.715,.849)*glow((fluid+11.)*.86)*smoothstep(.32,.67,grain(q*.026));
		col=fluid<-1.1 ? sea : mix(sea,col,smoothstep(-1.1,1.1,fluid));
	}
	col=bamboo(col,q,t,1.);
	col=bamboo(col,q,t,-1.);
	COLOR=print_page(col,p);
}
