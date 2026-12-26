shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec2 state;

// The caller name and caption are type set into the glass in real metres.
float stroke(float d, float weight) {
	float aa = max(.001,fwidth(d)*.63);
	return 1.-smoothstep(weight-aa,weight+aa,abs(d));
}

void fragment() {
	vec2 p = (UV-vec2(.5))*vec2(1.,2.09);
	vec3 sky = mix(vec3(.99,.68,.31),vec3(.059,.214,.286),smoothstep(.04,.91,p.y));
	float sun = 1.-smoothstep(.117,.128,length(p-vec2(.23,.21)));
	sky = mix(sky,vec3(1.,.91,.63),sun);
	vec3 sea = mix(vec3(.052,.222,.278),vec3(.04,.495,.564),smoothstep(-1.,.04,p.y));
	for(int i=0;i<4;i++){
		float f = float(i);
		float d = p.y+.041+f*.061-.023*sin(p.x*12.+f*1.73+state.x*.68);
		sea = mix(sea,vec3(.78,.94,.87),stroke(d,.004)*(.83-.13*f));
	}
	vec3 face = mix(sea,sky,smoothstep(.08,.093,p.y));
	float receiver = stroke(length(vec2(max(abs(p.x)-.061,0.),p.y-.964)),.024);
	face = mix(face,vec3(.032,.066,.083),receiver);
	vec2 q = p-vec2(0.,-.568+.105*state.y);
	float pulse = fract(state.x*.89);
	float ring = stroke(length(q)-.146,.006);
	ring += stroke(length(q)-.154-.103*pulse,.005)*(1.-pulse)*.84;
	q = mat2(vec2(.727,.686),vec2(-.686,.727))*q;
	float speaker = stroke(length(q-vec2(0.,.146))-.163,.016)*(1.-smoothstep(.069,.095,abs(q.x)));
	speaker = max(speaker,stroke(length(vec2(abs(q.x)-.077,q.y-.012)),.026));
	face = mix(face,vec3(.937,1.,.876),clamp(speaker+ring,0.,1.));
	float glaze = smoothstep(.31,.93,p.x-p.y*.21+VIEW.x*.27);
	ALBEDO = face+.121*glaze;
}
