shader_type spatial;
render_mode cull_disabled;
uniform vec2 gleam;
void fragment(){
	vec3 dye=COLOR.rgb;
	float flesh=step(.65,dye.r)*(1.-step(.65,dye.g));
	float green=1.-step(.63,dye.r);
	float stripe=sin(98.*UV.x+1.2*sin(22.*UV.y)+.32*sin(73.*UV.y));
	float p=fract(sin(dot(UV,vec2(811.,997.)))*4521.);
	dye = mix(dye,vec3(.863,.096,.099),flesh*.88);
	dye*=1.-.47*green*smoothstep(-.14,.67,stripe);
	dye+=vec3(.092,.037,.019)*flesh*p;
	ALBEDO=dye*(1.-.29*flesh);
	float glint=pow(max(0.,dot(normalize(NORMAL),normalize(VIEW+vec3(.31,.73,-.24)))),13.);
	ALBEDO+=vec3(.47,.26,.105)*glint*gleam.x;
	ROUGHNESS=.57-.26*flesh;
	EMISSION=dye*vec3(.21,.084,.025)+vec3(.39,.19,.11)*flesh*gleam.x*pow(max(0.,sin(UV.x*14.+gleam.y*5.)),8.);
}
