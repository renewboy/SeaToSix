shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

varying vec3 at;
varying vec3 axis;
void vertex(){
	at = VERTEX;
	axis = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

float oval(vec2 q,vec2 size) {
	float radius=length(q/size);
	float aa=clamp(fwidth(radius)*.55,.018,.4);
	return 1.-smoothstep(1.-aa,1.+aa,radius);
}

vec3 carp(vec3 ground,vec2 q,vec3 ink) {
	float u=q.x;
	q.y-=.18*u+.0017*cos(110.*u);
	float body=oval(q,vec2(.025,.0108));
	vec2 tail=q+vec2(.027,.0);
	float high=oval(mat2(vec2(.86,.51),vec2(-.51,.86))*tail,vec2(.014,.0051));
	float low=oval(mat2(vec2(.77,-.64),vec2(.64,.77))*tail,vec2(.012,.0047));
	float fin=oval(q-vec2(-.003,.007),vec2(.011,.008));
	float mark=max(max(body,fin),max(high,low));
	vec3 surface=mix(ground,ink,mark);
	float stripe=oval(q-vec2(.014,.002),vec2(.003,.003));
	surface=mix(surface,vec3(1.,.884,.61),stripe);
	return mix(surface,vec3(.12,.08,.05),oval(q-vec2(.014,.002),vec2(.0013)));
}

void fragment(){
	vec3 color=COLOR.rgb;
	float y=at.y;
	float a=atan(at.x,at.z+.000001);
	vec2 q=vec2((a+.16)*.14,y-.052);
	vec3 red=vec3(.84,.177,.089);
	vec3 jade=vec3(.085,.37,.36);
	if(y>.018 && y<.078){
		color=carp(color,q+vec2(.032,.006),red);
		color=carp(color,vec2(-q.x,q.y)+vec2(.044,-.006),jade);
		float stroke=abs(q.y+.017+.0016*sin(q.x*257.));
		float wake=(1.-smoothstep(.00032,.00107,stroke))*(1.-smoothstep(.058,.093,abs(q.x)));
		color=mix(color,jade,wake*.81);
	}
	float shine = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	color*=.71+.29*smoothstep(.004,.083,y);
	ALBEDO=color;
	EMISSION=color*vec3(.12,.098,.074)+vec3(.21,.18,.09)*shine;
	ROUGHNESS=.239;
	SPECULAR=.36;
}
