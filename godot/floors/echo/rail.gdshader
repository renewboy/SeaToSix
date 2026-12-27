shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D scale : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float age;
uniform int kind;
uniform float power;
uniform float glow;
uniform float grip;
uniform vec3 bend;
uniform float ambient;
uniform float ready;
uniform float origin;
uniform float reply;
uniform float gain;
varying vec3 site;
varying float u;

void vertex() {
	site = VERTEX;
	u = UV2.x;
	VERTEX += bend*sin(PI*u)*exp(-8.*pow(abs(u-grip),2.));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) n *= -1.;
	vec2 uv = vec2(site.x+site.z*.831,site.y+.139*site.z);
	float speckle = texture(scale,uv*1.23).r;
	float worn = texture(scale,uv*vec2(.117,.893)).r;
	float coarse = texture(grain,uv*1.27).r;
	vec3 iron = texture(rust,uv*1.3).rgb;
	float ridges = smoothstep(.58,.74,speckle*.64 + worn*.36);
	float rubbed = .142*smoothstep(.54,.88,n.y);
	float nick = smoothstep(.625,.706,speckle*.63+coarse*.14+worn*.23+rubbed*.48);
	float line = pow(clamp(n.y*.812+n.z*.392,0.,1.),38.);
	float grazing = pow(max(0.,1.-abs(dot(n,VIEW))),2.76);
	vec3 col = vec3(.034,.083,.127) + iron*.053;
	col *= .76 + .36*coarse;
	col = mix(col,iron*vec3(1.23,1.11,1.04),nick*.84);
	col += vec3(.091,.122,.153)*ridges;
	float pulse = exp(-age*3.8)*gain;
	float travel = mix(abs(u-origin),origin-u,reply);
	float wave = exp(-pow(abs(travel-age*1.76)*6.8,2.))*gain;
	float sweep = fract(clock*.329-.213*float(kind));
	float trace = exp(-pow(abs(u-sweep)*6.,2.)) * smoothstep(.0,.1,sweep) * (1.-smoothstep(.82,1.,sweep));
	float shine = pulse+1.04*wave+power*.71+trace*glow*.93;
	vec3 base = kind==1 ? vec3(.321,.793,1.) : vec3(.676,.929,1.);
	vec3 crest = mix(base,vec3(1.,.683,.312),reply*.67);
	EMISSION = vec3(.016,.034,.066)+vec3(.126,.208,.314)*smoothstep(-.41,.791,n.y);
	EMISSION += grazing*vec3(.331,.601,.744)*(.41+glow*.82);
	EMISSION += vec3(.212,.273,.305)*line*(coarse+.15);
	EMISSION *= .036+.57*ambient+.39*ready;
	EMISSION += crest*shine*(.34+.57*line+.54*grazing);
	ALBEDO = col;
	ROUGHNESS = .27+.16*worn+.28*nick;
	METALLIC = .59;
}
