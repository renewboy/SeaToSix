shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D emboss : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D salt : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rust : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int material_id;
uniform float power;
uniform vec4 wave;
uniform vec4 previous;
uniform vec3 timbre;
uniform float door;
varying vec3 site;
varying vec3 n0;

void vertex() {
	site = VERTEX;
	n0 = NORMAL;
}

float aggregate(vec2 p) {
	// Two sizes of chips in the stone treads, both faded below pixel density.
	float stone = texture(salt,p*.72).r;
	float gravel = texture(salt,p*2.72+.68).r;
	return smoothstep(.605,.73,stone) + .47*smoothstep(.54,.69,gravel)-.23;
}

float sounding(vec4 hit) {
	float t = hit.w;
	float d = distance(site,hit.xyz);
	float signed_distance = d-3.79*t;
	float crest = exp(-abs(signed_distance)*20.);
	float after = exp(-abs(signed_distance+.114)*29.);
	float body = exp(-abs(signed_distance+.57)*1.72);
	return (.94*crest+.48*after+.51*body)*exp(-t*1.19);
}

void fragment() {
	vec3 n = normalize(n0);
	vec3 coord = site;
	if (material_id==1) {coord *= vec3(1.62,.34,1.63);}
	vec3 w = abs(n)*abs(n);
	w *= w;
	w /= max(.0001, w.x+w.y+w.z);
	vec2 u = coord.zy;
	vec2 v = coord.xz;
	vec2 t = coord.xy;
	vec3 tile = texture(albedo,u).rgb*w.x + texture(albedo,v).rgb*w.y + texture(albedo,t).rgb*w.z;
	vec2 dx = texture(emboss,u).rg-.5;
	vec2 dy = texture(emboss,v).rg-.5;
	vec2 dz = texture(emboss,t).rg-.5;
	vec3 bevel = vec3(.0,dx.y,dx.x)*w.x + vec3(dy.x,.0,dy.y)*w.y + vec3(dz,.0)*w.z;
	vec2 cut = vec2(site.z+.73*site.x,site.y+.129*site.x);
	float broad = texture(salt,cut*.117).r;
	float detail = texture(salt,cut*1.28).r;
	float run = texture(salt,cut*vec2(.873,.071)).r;
	vec3 mineral = texture(rust,cut*1.758).rgb;
	float wear = .57*detail+.29*broad+.14*run;
	float value = dot(tile,vec3(.29,.52,.19));
	vec3 dye = COLOR.rgb;
	float rim = 1.-max(max(abs(n.x),abs(n.y)),abs(n.z));
	float wet = .81;
	float conductor = .0;
	float strength = .57;
	if (material_id==0) {
		// Flaked mineral paint and the darker tide along the skirting.
		float low = 1.-smoothstep(.744,1.24,site.y+.084*broad);
		float nick = smoothstep(.647,.737,wear+.041*low);
		vec3 lime = mix(vec3(.239,.294,.315),vec3(.688,.719,.71),detail);
		dye *= .47 + .91*value + .141*broad;
		dye = mix(dye, lime,nick*.67);
		dye *= .81+.24*broad+.094*run-low*.18;
		dye *= 1.-.21*exp(-abs(site.y-1.772)*28.);
		wet = .892;
		strength = .91;
	} else if (material_id==1) {
		// Long fibres remain visible below the varnish. Exposed edges are lighter.
		dye *= .52+tile*1.175;
		dye += vec3(.157,.109,.055)*smoothstep(.54,.706,wear)*(.41+2.85*rim);
		wet = .494+.162*detail;
		strength = .82;
	} else if (material_id==2) {
		float flakes = smoothstep(.613,.703,wear+.116*rim);
		dye *= .67+.441*value+.189*broad;
		dye = mix(dye,mineral*vec3(.986,.729,.594),flakes*.88);
		dye += vec3(.27,.284,.278)*rim*.65;
		wet = clamp(.241+.221*broad+.27*flakes,.23,.81);
		conductor = mix(.55,.15,flakes);
		strength = .31+.38*flakes;
	} else {
		vec2 paving = (site.zy*w.x+site.xz*w.y+site.xy*w.z);
		float terrazzo = aggregate(paving);
		dye *= .57+.64*value+.196*detail + terrazzo*.225;
		dye += vec3(.061,.082,.096)*rim;
		wet = .632+.19*broad;
		strength = .619;
	}
	vec3 tangent = bevel - n*dot(bevel,n);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*tangent*strength);
	float signal = sounding(wave)+.68*sounding(previous);
	float broadside = smoothstep(1.46,1.72,site.x);
	float aperture = (material_id==1 ? broadside*door : 0.);
	ALBEDO = dye*(.26+.74*power+.88*signal);
	ROUGHNESS = wet;
	METALLIC = conductor;
	float edge = pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float halo = exp(-length(site-vec3(-.354,1.643,-3.12))*1.3);
	EMISSION = (dye*vec3(.042,.075,.116) + vec3(.081,.169,.24)*edge*(1.-wet))*(.059+.94*power)
		+ vec3(.035,.127,.169)*halo*power
		+ timbre*(.61+.79*edge+.45*rim)*signal
		+ vec3(.279,.114,.031)*aperture*(.21+1.7*rim+.22*value);
}
