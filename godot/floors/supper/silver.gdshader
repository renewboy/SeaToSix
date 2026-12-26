shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float turn;
uniform float clock;
varying vec3 world;
varying vec3 n;
varying vec3 point;
void vertex(){
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	point = VERTEX;
}

void fragment(){
	vec3 v = normalize(world-CAMERA_POSITION_WORLD);
	vec3 r = reflect(v,normalize(n));
	vec3 ink = vec3(.092,.142,.201);
	vec3 blue = vec3(.34,.58,.73);
	vec3 steel = mix(vec3(.16,.22,.26),vec3(.89,.93,.89),smoothstep(-.30,.31,r.y));
	float frame = 1.-smoothstep(.018,.092,abs(r.x+.47));
	steel = mix(steel,ink,frame*.75);
	steel += vec3(.24,.14,.071)*exp(-abs(r.x-.44)*19.);
	if (UV.y < .5 && n.y>0.) {
		vec2 q = vec2(point.x/.046,point.z/.063);
		float h = .28 + .22*r.y - .24*r.x + .94*q.y;
		float ripple = sin(q.x*43.+31.*h+clock*2.)*sin(h*68.-clock*.71);
		vec3 sky = mix(vec3(.99,.64,.43),vec3(.30,.46,.79),smoothstep(-.1,.44,-h));
		float clouds = sin(q.x*7.4-q.y*16.)+.44*sin(q.y*18.+q.x*6.);
		sky = mix(sky,vec3(1.,.829,.67),.66*smoothstep(.34,.84,clouds));
		vec3 sea = mix(blue,ink,smoothstep(-.42,.95,h))+.06*ripple;
		float track = exp(-abs(q.x+.14-.23*turn)*8.);
		sea += vec3(.91,.63,.25) * smoothstep(.22,.93,ripple+.19)*track;
		float disk = length(vec2(q.x+.14-.23*turn,h+.154));
		vec3 sunset = mix(sky,sea,smoothstep(-.02,.016,h+.008*ripple));
		sunset += vec3(1.,.73,.33) * (.60*exp(-disk*4.4) + 1.-smoothstep(.131,.165,disk));
		steel = mix(sunset,steel,.04+.96*smoothstep(.78,1.,UV.x));
		steel += vec3(.48,.36,.20)*smoothstep(.958,.986,UV.x);
	} else if (UV.y > .5) {
		float u = abs(UV.x);
		float vhandle = UV.y-1.;
		float border = 1.-smoothstep(.018,.073,abs(u-.77));
		steel = mix(steel,ink,.39+.48*border);
		steel += vec3(.89,.66,.30)*smoothstep(.74,.98,u);
		float star = length(vec2(UV.x,vhandle*12.-10.25));
		steel += vec3(1.,.68,.27)*exp(-star*5.5)*(.8+.4*sin(4.*clock));
	}
	float rim = pow(1.-abs(dot(v,normalize(n))),2.);
	ALBEDO = steel+vec3(.27,.21,.141)*rim;
}
