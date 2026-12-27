shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;

// An orthographic metre on this stage spans 100 logical pixels.
// Stream, individual drops and sunlit aerosol use one ballistic clock.
uniform vec4 breath; // age, launch speed (m/s), crosswind, strength
uniform vec3 drift; // movement since the start of the breath
uniform sampler2D ripples : repeat_enable,filter_linear_mipmap;
uniform float dusk;
uniform float extra;
varying vec3 pigment;
varying float alpha;
varying vec2 haze_uv;
varying flat float layer;
const float G = 9.81;

float rand1(float a) {
	return fract(sin(a*37.456+65.23)*748.465);
}

void vertex() {
	float seed=UV2.y;
	float age=breath.x;
	float force=breath.w;
	float wind=breath.z;
	float duration=.41+.29*force+extra;
	float radius=.051+.057*force+.056*extra;
	float r=rand1(seed);
	float a=rand1(seed+7.112);
	float az=seed*2.4;
	layer=UV2.x;
	float water=float(layer<.5);
	float pearl=float(layer>.5 && layer<1.5);
	float mist=float(layer>1.5 && layer<2.5);
	haze_uv=vec2(0.);
	if(layer>2.5) {
		float drum=age-.21*(seed-.17);
		float size=.028+.374*clamp(1.-exp(-3.33*drum),0.,1.);
		size*=.76+.31*force;
		vec2 q=VERTEX.xy*vec2(1.,.28)*(size+.019*(UV.y-.5));
		float flicker=sin(11.*TAU*UV.x+age*5.);
		VERTEX=vec3(q.x,q.y+.011*flicker,.066);
		alpha=smoothstep(.0,.034,drum)*(1.-smoothstep(.27,.89,drum))*(.68+.24*flicker);
		pigment=mix(vec3(.38,.968,1.),vec3(1.,.903,.532),seed*.78);
	} else {
		float speed=breath.y*mix(.78,1.035,a);
		float vx=wind+cos(az)*(.36+1.58*r)*(.61+.39*force);
		float vz=sin(az)*(1.22*r+.38);
		float life=2.*speed/G;
		float t=UV.x*life;
		float born=age-t;
		if (layer>.5) {
			born=rand1(seed+1.9)*duration;
			t=age-born;
		}
		float fade=smoothstep(.0,.084,born+.043)*(1.-smoothstep(duration*.66,duration,born));
		fade*=smoothstep(-.024,.006,t)*(1.-smoothstep(life*.78,life*1.04,t));
		float leg=clamp(t,.0,life);
		float height=leg*(speed-.5*G*leg);
		vec3 dir=normalize(vec3(vx,speed-G*leg,vz));
		vec3 side=normalize(cross(dir,vec3(.0,.0,1.)));
		vec3 face=cross(side,dir);
		vec3 p=vec3(vx*leg,height,vz*leg);
		p-=drift*min(1.,leg/max(.05,age));
		float w=leg/life;
		vec3 n=NORMAL;
		if (layer<.5) {
			// The outer jets atomise first. Heavier beads fall in their wake.
			vec3 radial=VERTEX.x*side+VERTEX.z*face;
			float body=1.-smoothstep(.23,.63+.23*a,w);
			float crest=.78+.22*sin(31.*leg-19.*age+az);
			p+=radial*radius*body*(.19+.28*a)*crest;
			n=radial;
			fade*=body*(.72+.28*crest);
		} else if (layer<1.5) {
			float scale=(.009+.032*pow(a,3.))*(.77+.38*force);
			p+=scale*(side*VERTEX.x+dir*VERTEX.y*(1.+.62*abs(1.-2.*w))+face*VERTEX.z);
			n=side*NORMAL.x+dir*NORMAL.y+face*NORMAL.z;
		} else {
			// Spray brakes in the air as the breeze takes the fine mist.
			float age_air=max(.0,t);
			p.y+=.42*age_air*age_air;
			p.x+=.16*sin(5.*age_air+az)+.48*wind*age_air*age_air;
			p.xy+=VERTEX.xy*(.19+.54*age_air)*(.6+.74*a);
			p.z-=.66;
			fade*=smoothstep(.025,.26,w)*(1.-smoothstep(.56,.94,w));
			haze_uv=UV+vec2(.025*seed-.13*age_air,.18*age_air);
		}
		vec3 sun=normalize(vec3(-.48,.82,.47));
		float edge=pow(1.-abs(n.z),1.5);
		float light=max(.0,dot(n,sun));
		float flash=pow(max(.0,dot(n,normalize(sun+vec3(0.,0.,1.)))),16.);
		vec3 colour=mix(vec3(.024,.34,.54),vec3(.22,.866,.925),.34+.47*light+.17*a);
		colour=mix(colour,vec3(.87,.995,.953),.31*pearl+.39*edge);
		colour+=vec3(1.,.858,.521)*(flash*.91+.28*light*light+.135*dusk);
		pigment=mix(colour,mix(vec3(.703,.946,1.),vec3(1.,.912,.696),a),mist*.91);
		alpha=fade*(water*.87+pearl*.97+mist*.42);
		VERTEX=p;
	}
}

void fragment() {
	float strength=alpha;
	if(layer>1.5 && layer<2.5) {
		vec2 q=UV*2.-1.;
		float grain=texture(ripples,haze_uv*.46).g;
		strength*=1.-smoothstep(.0,.94,length(q)+.49*(grain-.5));
	}
	if (strength<.006) discard;
	ALBEDO=pigment;
	ALPHA=clamp(strength,.0,1.);
}
