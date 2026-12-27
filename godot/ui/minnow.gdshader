shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform bool hot;
uniform bool pressed;
uniform vec3 icon;

float cover(float d, float pixel) {
	return clamp(.5-d/pixel,0.,1.);
}

float round_join(float a, float b, float radius) {
	float k = max(radius-abs(a-b),0.);
	return max(a,b)+k*k*(.25/radius);
}

// The flanks meet at the tip. Each boundary has a unit normal so the ink
// follows the silhouette at a constant width, including on the diagonal.
float body(vec2 p) {
	vec2 q = vec2(p.x,abs(p.y));
	float bow = dot(q,vec2(-.707107,.707107));
	float back = dot(q-vec2(6.,6.47),vec2(-.233,.972));
	float side = dot(q-vec2(11.,7.67),vec2(.165,.986));
	float stern = dot(q-vec2(16.,6.83),vec2(.622,.783));
	return round_join(round_join(bow,back,1.22),round_join(side,stern,1.1),1.18);
}

float tail(vec2 p) {
	vec2 q = vec2(p.x,abs(p.y));
	float lobe = dot(q,vec2(-.579,.816));
	float fork = dot(q-vec2(10.,0.),vec2(.944,-.331));
	return round_join(lobe,fork,.7);
}

void fragment() {
	vec2 offset = UV*icon.z-icon.xy;
	vec2 p = vec2(offset.x+offset.y,offset.y-offset.x)*.70710678;
	p /= pressed ? .905 : 1.;
	float pixel = length(dFdx(p));
	vec2 t = p-vec2(17.7,0.);
	t.y -= sin(clock*5.)*1.55*smoothstep(.0,13.,t.x);
	float hull = body(p);
	float fin = tail(t);
	float edge = min(hull,fin);

	vec3 ink = vec3(.024,.194,.226);
	bool bright = hot || pressed;
	vec3 shell = bright ? vec3(.197,.852,.816) : vec3(1.,.951,.802);
	vec3 shade = bright ? vec3(.012,.424,.533) : vec3(.386,.682,.73);
	if (pressed) shell = vec3(.06,.732,.788);
	// Pearl lit from the top left. The narrow highlight follows the arch
	// of the back, with a cooler reflection along the underside.
	vec2 bevel = (p-vec2(10.1,-1.18))/vec2(11.4,7.4);
	float volume = sqrt(max(0.,1.-dot(bevel,bevel)));
	vec3 silk = mix(shade,shell,volume);
	silk = mix(silk,shade,.59*smoothstep(.75,5.3,p.y));
	silk = mix(silk,shade,.42*cover(16.-p.x+.59*p.y,pixel));
	float arc_x = (p.x-11.8)*.21;
	float crescent = abs(p.y+4.18-1.65*arc_x*arc_x);
	float sheen = cover(crescent-.72+.54*arc_x*arc_x,pixel);
	vec3 glint = bright ? vec3(.63,1.,.948) : vec3(1.,.996,.971);
	silk = mix(silk,glint,.76*smoothstep(.1,3.5,-p.y));
	silk = mix(silk,vec3(1.),sheen);
	silk += vec3(.13,.19,.16)*cover(abs(p.y-3.4+.10*(p.x-12.))-.51,pixel);

	// Two folded coral lobes and their lit creases.
	vec3 coral = mix(vec3(1.,.434,.245),vec3(.875,.155,.107),cover(-t.y,pixel));
	coral = mix(coral,vec3(1.,.651,.327),cover(t.y+.44*t.x,pixel));
	coral = mix(coral,vec3(1.,.322,.177),cover(.36*t.x-t.y,pixel));
	coral = mix(coral,vec3(.788,.132,.111),cover(abs(t.y)-.44,pixel));

	float line = max(1.82,pixel*1.18);
	vec3 color = mix(ink,coral,cover(fin+line*.69,pixel));
	color = mix(color,ink,cover(hull,pixel));
	color = mix(color,silk,cover(hull+line,pixel));

	// Dark crescent at the gill, and a round pinpoint in the eye.
	float gill = max(abs(length(p-vec2(10.43,0.))-4.32)-.64,12.9-p.x);
	color = mix(color,ink,cover(gill,pixel));
	vec2 eye = p-vec2(9.18,-1.414);
	color = mix(color,vec3(.012,.14,.181),cover(length(eye)-2.26,pixel));
	color = mix(color,vec3(1.),cover(length(eye+vec2(1.12,0.))-.79,pixel));

	float coverage = cover(edge,pixel);
	if (bright && p.x<0.) {
		float r = length(offset)-(pressed ? 4.8 : 6.15+.56*sin(clock*4.));
		float arc = max(abs(r)-.79,p.x+3.1);
		float ring = cover(arc,pixel);
		coverage = ring + (1.-ring)*.86*cover(arc-.8,pixel);
		vec3 sun = pressed ? vec3(1.,.78,.42) : vec3(1.,.988,.875);
		color = mix(ink,sun,ring/max(.001,coverage));
	}
	COLOR = vec4(color,coverage*COLOR.a);
}
