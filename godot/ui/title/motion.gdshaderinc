// Both cameras use the same 2500 x 660 stage. Each vertex identifies a
// letter (units digit) and the joint it belongs to (tens digit).
float position_x(float id) {
	if (id < .5) return -1007.;
	if (id < 1.5) return -605.;
	if (id < 2.5) return -200.;
	if (id < 3.5) return 189.;
	if (id < 4.5) return 562.;
	return 979.;
}

mat2 spin(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

vec3 articulate(vec3 v, float id, float track, float t, float near_amount) {
	if (track < .5) return v;
	float wind = sin(t*2.4+id);
	if (id < .5) {
		if (track < 1.5) {
			float hinge = 130.+.17*v.x;
			v.yz = spin(-.025*(1.+wind)-.59*near_amount)*(v.yz-vec2(hinge,26.))+vec2(hinge,26.);
		} else if (track < 2.5) {
			vec2 hip = vec2(-21.,-118.);
			v.xy = hip+spin(sin(3.6*t)*(.023+.123*near_amount))*(v.xy-hip);
		} else {
			v.xy = spin(.05*wind*near_amount)*v.xy;
		}
	} else if (id < 1.5) {
		if (track < 3.5) {
			if (track>1.5 && track<2.5) {
				vec2 base = vec2(-53.,64.);
				v.xy = base+spin((.109+.31*near_amount)*sin(t*3.1))*(v.xy-base);
			}
			if (track > 2.5) {
				vec2 peg = vec2(118.,77.);
				v.xy = peg+spin((.071+.21*near_amount)*sin(t*2.97))*(v.xy-peg);
			}
			v.xy = spin(.022*wind+.085*near_amount*sin(t*3.8))*(v.xy-vec2(52.,99.))+vec2(52.,99.);
			v.y += 2.4*wind+near_amount*(24.+8.*wind);
			v.z += 9.*near_amount;
		} else {
			v.y += (3.7+8.*near_amount)*sin(t*2.36-track)+near_amount*11.;
		}
	} else if (id < 2.5) {
		if (track < 1.5) {
			vec2 keel = vec2(84.,-98.);
			v.xy = keel+spin((.039+.108*near_amount)*sin(t*2.8))*(v.xy-keel);
			v.xy += vec2(-57.*near_amount,2.1*wind+13.*near_amount);
		} else if (track < 2.5) {
			v.y += 41.*near_amount;
		} else {
			v.xy = spin(.022*near_amount*wind)*v.xy;
		}
	} else if (id < 3.5) {
		if (track < 1.5) {
			vec2 hook = vec2(28.,191.);
			v.xy = hook+spin((.07+.33*near_amount)*sin(4.31*t))*(v.xy-hook);
		} else {
			v.xy = spin(.019*near_amount*wind)*v.xy;
		}
	} else if (id < 4.5) {
		if (track < 2.5) {
			float rim = track<1.5 ? -127. : 134.;
			vec2 hinge = vec2(rim,15.);
			v.xz = hinge+spin((track<1.5 ? 1.49 : -1.47)*near_amount)*(v.xz-hinge);
		} else {
			v.y += 2.7*wind+near_amount*15.;
		}
	} else if (track < 3.5) {
		float flow = 3.*t-1.5*track;
		v.y += (1.+6.4*near_amount)*sin(flow);
		v.x -= near_amount*(22.+13.*cos(flow));
		v.z += near_amount*12.;
	} else {
		float tension = smoothstep(-60.,95.,v.x)*near_amount;
		v.xy += tension*vec2(10.,6.+7.*sin(t*4.7));
	}
	return v;
}

vec3 pose_mark(vec3 v, inout vec3 normal, float code, float t, vec3 aim, float arrival) {
	float id = mod(floor(code+.5),10.);
	float x = position_x(id);
	float n = t*1.81-id*.81;
	float u = clamp((arrival-.115*id)/.86,0.,1.);
	float settle = 1.-smoothstep(.0,1.,u);
	float crest = sin(u*3.141593);
	float distance_x = x/2500.+.5-aim.x;
	float nearby = aim.z*exp(-92.*distance_x*distance_x);
	v = articulate(v,id,floor((code+.5)*.1),t,nearby);
	float pitch = .046+.038*sin(n+.47)+.34*settle-.09*crest+nearby*(aim.y-.5)*.31;
	float yaw = -.048+.053*cos(n)-.41*settle+nearby*distance_x*1.9;
	float tilt = .012*sin(n-.31)+.048*cos(3.1*id)*settle;
	v.yz = spin(pitch)*v.yz;
	v.xz = spin(yaw)*v.xz;
	v.xy = spin(tilt)*v.xy;
	normal.yz = spin(pitch)*normal.yz;
	normal.xz = spin(yaw)*normal.xz;
	normal.xy = spin(tilt)*normal.xy;
	float height = 6.4*sin(n)-78.*settle+29.*crest+22.*nearby;
	v.z += 50.*nearby-75.*settle;
	v.xy *= 1.+.027*nearby+.013*crest-.112*settle;
	v *= smoothstep(.0,.52,arrival-.115*id);
	v.xy += vec2(x,height-4.);
	return v;
}

// Apricot enamel covers the dot, the left stroke and the upper harbour.
// The china, sails and sun have their own tracks and keep their own light.
vec3 apricot(vec3 ink,vec2 p,float code) {
	if (abs(code-2.)>.4) return ink;
	float body = max(1.-smoothstep(-90.,-65.,p.x),smoothstep(-13.,18.,p.y));
	float pigment = body*smoothstep(.10,.33,ink.r-ink.b)*(1.-smoothstep(.62,.92,ink.b));
	vec3 honey = vec3(min(1.,ink.r*1.073),ink.g*.98,max(.0,ink.b*.61-.026));
	return mix(ink,honey,pigment);
}

vec3 enamel(vec4 dye,vec3 normal,vec3 p,float code,float t) {
	float id = mod(floor(code+.5),10.);
	vec3 ink = mix(vec3(.073,.123,.233),dye.rgb,smoothstep(.0,.74,dye.a));
	vec3 n = normalize(normal+vec3(0.,0.,.001));
	vec3 lamp = normalize(vec3(-.38+.21*sin(t*.91),.56,1.));
	float light = max(0.,dot(n,lamp));
	float glint = pow(max(reflect(-lamp,n).z,0.),35.);
	vec3 front = apricot(ink,p.xy,code)*(.955+.072*light);
	if (id>.5 && id<1.5) {
		float wave = sin(p.x*.05+3.4*sin(p.y*.03+t)+t*2.2);
		front += vec3(.045,.102,.11)*smoothstep(.8,1.,wave)*smoothstep(.1,.72,ink.b);
	} else if (id>2.5 && id<3.5) {
		vec2 d = (p.xy-vec2(29.,157.))*.019;
		front += vec3(.27,.157,.046)*exp(-dot(d,d))*(.56+.38*sin(t*3.21)+.06*sin(t*8.6));
	}
	float sweep = mod(t*.154+.09,1.66)-.33;
	float line = (position_x(id)+p.x+.34*p.y)/2500.+.5-sweep;
	float sheen = exp(-line*line*530.)*.085;
	return front+vec3(1.,.93,.74)*(sheen+.092*glint)*smoothstep(.10,.7,ink.r+ink.b);
}
