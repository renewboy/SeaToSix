shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 shoulder;
uniform vec2 toss;
varying vec3 rest;
varying vec3 axis_normal;
varying flat float finish;
varying flat float pivot;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	rest = VERTEX;
	axis_normal = NORMAL;
	finish = UV2.y;
	pivot = UV2.x;
	float t = TIME;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (rest.y<-.408) {
		float loose = smoothstep(.0,.075,-rest.y-.408);
		float flick = .17+.09*sin(t*6.5)+.21*toss.y*sin(13.*toss.x);
		mat2 curl = turn(flick*loose);
		p.yz = curl*(p.yz+vec2(.408,0.))-vec2(.408,0.);
		n.yz = curl*n.yz;
	}
	if (pivot > 0.) {
		bool middle = pivot > 6.;
		vec2 foot = middle ? vec2(0.) : shoulder.x*vec2(cos(pivot),sin(pivot));
		vec3 pin = vec3(foot.x,-shoulder.y,foot.y);
		// Rotate the rigid pipes and the striker about their own ties.
		float tap = toss.y*sin(17.*toss.x);
		// At the strike height there is 11 mm of travel before a pipe
		// must follow the edge of the clapper.
		float follow = middle ? tap : .55*tap+.08*toss.y*sin(21.*toss.x+pivot);
		mat2 sway = turn(.052*sin(t*3.2)+.119*follow);
		mat2 wind = turn(.08+.041*sin(t*4.5)+.012*sin(t*5.2+pivot));
		p -= pin;
		p.xy = sway*p.xy;
		n.xy = sway*n.xy;
		p.yz = wind*p.yz;
		n.yz = wind*n.yz;
		p += pin;
	}
	if (pivot >= 0.) {
		mat2 swing = turn(.053*sin(t*2.5)+.046*sin(t*1.63));
		mat2 pull = turn(toss.y*(.38*sin(toss.x*9.)+.21*sin(toss.x*5.3)));
		p.yz = swing*p.yz;
		n.yz = swing*n.yz;
		p.xy = pull*p.xy;
		n.xy = pull*n.xy;
	}
	VERTEX = p;
	NORMAL = n;
}

void fragment() {
	float brass = float(finish==1.);
	float lacquer = float(finish==8.);
	float cord = float(finish==9.);
	vec3 local = normalize(axis_normal);
	vec3 n = normalize(NORMAL);
	vec3 world = mat3(INV_VIEW_MATRIX)*n;
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float edge = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	vec3 color = COLOR.rgb;
	float cavity = 1.;
	if (finish==0.) {
		if (pivot>0. && pivot<6.) {
			vec2 radius = rest.xz-shoulder.x*vec2(cos(pivot),sin(pivot));
			float grain = texture(timber,vec2(UV.x,-rest.y)*vec2(1.,1.15)+pivot*.29).r;
			cavity = mix(.21,1.,smoothstep(-.009,.001,dot(local.xz,radius)));
			color *= (.60+.74*grain)*(.59+.41*smoothstep(.212,.26,-rest.y));
		} else {
			float grain = texture(timber,(rest.xz+rest.y*.45)*vec2(2.4,6.3)).r;
			color *= .64+.83*grain;
		}
	} else if (cord>.5 && rest.y<-.405) {
		float strands = UV.x*72.+UV.y*.29;
		float visibility = 1.-smoothstep(.19,.64,fwidth(strands));
		color *= .88+.12*visibility*cos(TAU*strands);
	}
	float sky = .5+.5*world.y;
	float gold = smoothstep(-.6,.95,dot(world,normalize(vec3(.82,.41,-.36))));
	float gloss = .16+.79*brass+.56*lacquer-.15*cord;
	// Reflected strips of skylight and warm window light on the rounded rims.
	float window = pow(max(0.,dot(reflected,normalize(vec3(.45,.23,-.71)))),12.);
	float horizon = exp(-abs(reflected.y-.14)*6.);
	vec3 shine = vec3(1.,.81,.48)*window+vec3(.56,.8,1.)*(.38*horizon+.31*edge);
	ALBEDO = color*cavity;
	METALLIC = .73*brass;
	ROUGHNESS = .64-.36*brass-.35*lacquer+.22*cord;
	EMISSION = cavity*(color*(vec3(.26,.19,.18)+vec3(.10,.15,.21)*sky+
		vec3(.37,.29,.17)*gold) + gloss*shine*mix(vec3(1.),color,brass));
}
