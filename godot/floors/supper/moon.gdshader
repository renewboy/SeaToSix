shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 moon;
uniform float clock;
uniform float tide;
uniform float chime;
varying vec3 ray;

void vertex(){
	ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}

void fragment(){
	vec3 direction=normalize(ray);
	vec2 uv=direction.xy/max(.05,-direction.z);
	vec3 air=mix(vec3(.016,.063,.157),vec3(.146,.418,.58),1.-smoothstep(-.21,.115,uv.y));
	air+=vec3(.35,.182,.097)*exp(-abs(uv.y+.114)*19.)*(.58+.42*tide);
	vec2 point=(direction-normalize(moon)).xy;
	float d=length(point);
	vec2 band=uv*vec2(.42,1.35)+clock*vec2(-.0014,.00042);
	float vapor=texture(field,band).r;
	float thin=texture(field,band*2.43+vapor*.18).r;
	float cloud=smoothstep(.48,.88,vapor*.84+.42*thin)*(.32+.68*thin);
	vec2 gleam=uv*vec2(86.,81.);
	vec2 cell=floor(gleam);
	vec2 key=fract(sin(vec2(dot(cell,vec2(13.7,89.1)),dot(cell,vec2(81.2,31.3))))*19331.21);
	vec2 delta=fract(gleam)-.16-.63*key;
	float star=smoothstep(.89,.99,key.x)*(.53+.47*cos(key.y*37.+2.23*clock));
	air+=vec3(.72,.94,1.)*star*exp(-dot(delta,delta)*88.);
	float glow=exp(-d*13.)+.28*exp(-d*3.1);
	air+=vec3(.44,.58,.67)*glow*(.54+.17*tide+.19*chime);
	float radius=.037;
	float disk=1.-smoothstep(radius-fwidth(d),radius+fwidth(d),d);
	float crater=texture(field,point*8.7+vec2(.52,.34)).r;
	float dust=texture(field,point*27.).r;
	float height=sqrt(max(.0,1.-d*d/(radius*radius)));
	vec3 white=vec3(1.,.963,.789)*(.63+.26*height+.18*crater+.12*dust);
	air=mix(air,white,disk);
	vec3 wisp=vec3(.165,.304,.476)+vec3(.81,.57,.42)*glow;
	air=mix(air,wisp,.52*cloud);
	ALBEDO=OUTPUT_IS_SRGB?air:pow(air,vec3(2.2));
}
