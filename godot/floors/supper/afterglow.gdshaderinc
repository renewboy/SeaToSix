// On the dome and the egg we use the same ray to the solar photosphere.
// This keeps the edge, the wisps in front and the halo continuous at any zoom.
vec3 evening(vec3 sight, vec3 solar, float time, sampler2D field) {
	vec3 d = normalize(sight);
	vec2 p = d.xy / max(.05,-d.z);
	float h = max(.0,d.y+.013);
	vec2 q = p*vec2(.52,.91)+vec2(.0019,-.00045)*time;
	float broad = texture(field,q+.21).r;
	float drift = texture(field,q*2.27-.0015*time).r;
	vec2 wisps = q+vec2(drift,broad)*.037;
	float streak = texture(field,wisps*vec2(1.47,6.1)).r;
	float fleck = texture(field,wisps*vec2(3.71,15.47)).r;
	float salt = texture(field,p*vec2(18.4,26.3)).r;
	float film = .39*broad+.23*drift+.29*streak+.09*fleck;
	float cirrus = smoothstep(.486,.736,film+.066*sin(p.y*39.+3.*drift));
	vec3 sky = mix(vec3(1.,.724,.441),vec3(.964,.467,.372),smoothstep(.01,.128,h));
	sky = mix(sky,vec3(.513,.322,.491),smoothstep(.107,.319,h));
	sky = mix(sky,vec3(.147,.218,.417),smoothstep(.24,.54,h));
	vec3 chalk = mix(vec3(1.,.756,.527),vec3(.909,.476,.471),smoothstep(.07,.35,h));
	sky = mix(sky,chalk,cirrus*.74);
	sky += (.089*drift+.062*fleck+.042*salt-.089)*vec3(1.,.86,.94);
	// The squared radius measures the impact parameter of this ray.
	// The disk has a limb-darkened core and a small band of refracted light.
	float r = length(cross(d,solar))/.0368;
	float edge = max(.019,1.68*fwidth(r));
	float dist = max(.0,r-1.);
	float scatter = exp(-dist*1.46);
	float aureole = exp(-dist*6.4);
	float rim = exp(-abs(r-1.)*23.);
	float air = exp(-.297*r);
	vec3 pale = vec3(1.,.878,.609);
	sky = mix(sky,vec3(1.,.594,.279),air*.58);
	sky = mix(sky,pale,scatter*.72);
	sky += vec3(.19,.124,.125)*aureole + vec3(.074,.063,.057)*rim;
	float mu = sqrt(max(.0,1.-r*r));
	float elevation = clamp((d.y-normalize(solar).y)*4.47+.49,0.,1.);
	float grain = .45*texture(field,p*4.07+drift*.031).r+.24*fleck+.31*salt;
	vec3 orange = vec3(1.,.453,.139);
	vec3 core = mix(orange,vec3(1.,.956,.704),smoothstep(-.19,.98,elevation+.23*mu));
	core = mix(core,vec3(1.,.999,.877),.76*mu*mu);
	core += vec3(.041,.094,.139)*(grain-.41);
	core += vec3(.126,.083,.061)*rim;
	float disk_mask = 1.-smoothstep(1.-edge,1.+edge,r);
	sky = mix(sky,core,disk_mask);
	// Wind shear separates thin, warm fog on the water from cooler high silk.
	vec2 thread = p*vec2(.76,6.6)+vec2(.0048,.0006)*time;
	thread.y += .051*drift+.014*streak+.094*p.x;
	float grain_a = texture(field,thread).r;
	float grain_b = texture(field,thread*vec2(2.1,1.84)+.037*grain_a).r;
	float yarn = .71*grain_a+.29*grain_b+.106*fleck;
	float low = 1.-smoothstep(.081,.211,h);
	float rag = smoothstep(.578,.813,yarn+.027*low);
	float layer = 1.-smoothstep(.0,.013,abs(h-.139-.005*drift+.022*p.x));
	vec3 veil = mix(vec3(.667,.257,.293),vec3(1.,.58,.29),.63*scatter+.21*low);
	veil += vec3(.25,.16,.139)*smoothstep(.548,.681,yarn);
	sky = mix(sky,veil,(.31*low+.08+.36*layer)*rag*(1.-.49*mu));
	sky += vec3(.055,.033,.025)*rim;
	sky += (.017*salt-.0085)*vec3(1.,.95,.81);
	return sky;
}
