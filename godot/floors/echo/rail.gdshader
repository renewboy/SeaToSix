shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float age;
uniform int kind;
uniform float power;
uniform float glow;
varying vec3 p;

void vertex() { p = VERTEX; }

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) n *= -1.;
	vec2 uv = p.xy + vec2(.45,.19)*p.z;
	vec3 metal = texture(rust,uv*3.13).rgb;
	float old = texture(grain,uv*4.72).r;
	float nick = smoothstep(.568,.669,metal.r*.71+old*.33);
	float crown = pow(clamp(n.y*.86+n.z*.41,0.,1.),28.);
	float grazing = pow(1.-abs(dot(n,VIEW)),2.1);
	vec3 col = vec3(.022,.081,.133) + metal*.104;
	col += vec3(.104,.169,.201)*smoothstep(-.22,.89,n.y);
	col += vec3(.227,.377,.48) * crown * (.63+old*.6);
	col = mix(col,metal * vec3(1.24,1.26,1.23),nick*.81);
	float pulse = exp(-age*3.1);
	float wave = exp(-pow(abs(UV2.x-age*1.82)*5.6,2.));
	float trace = exp(-pow(abs(UV2.x-fract(clock*.34-.21*float(kind)))*6.,2.));
	col += vec3(.311,.682,.923) * (pulse+.46*wave+power*.39+trace*glow*.31) * (.45+crown+.6*grazing);
	col += vec3(.517,.718,.851)*grazing*(.31+glow*.62);
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
}
