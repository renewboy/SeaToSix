shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, fog_disabled;

uniform sampler3D turbulence : repeat_enable, filter_linear;
uniform float clock;
uniform float wind;
varying vec3 entry;
varying vec3 direction;
varying vec3 ratio;
varying float altitude;
varying flat float seed;
varying flat float detail_lod;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	entry = 2.*VERTEX;
	VERTEX.x += (.06 + .012*wind) * sin(6.28*seed + clock*.031);
	vec3 ray = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
	direction = ray / span;
	ratio = span / span.y;
	// Keep the remote shapes stable as the camera moves. Spectral detail
	// smaller than a pixel in the most distant view is filtered out here.
	float apparent_height = span.y / max(1.,length(MODEL_MATRIX[3].xyz));
	detail_lod = smoothstep(.048,.253,apparent_height);
	altitude = normalize(ray).y;
}

float density(vec3 p, vec3 uv) {
	float n = textureLod(turbulence,uv,0.).r;
	float detail = textureLod(turbulence,uv*mix(1.61,3.25,detail_lod) + clock*.0017,0.).r;
	vec3 q = p;
	q.y += .167 + .298*(2.*seed-1.)*p.x + .125*sin(6.53*p.x-seed*11.1);
	q.z += .219*(seed-.51)*p.x;
	q.y *= mix(2.08,1.16,smoothstep(-.22,.05,q.y));
	q.xz *= vec2(1.19,1.52);
	float cover = 1.-dot(q,q) + 1.089*(n-.582) + mix(.157,.352,detail_lod)*(detail-.554);
	return smoothstep(.067,.467,cover) * (1.-smoothstep(.82,.99,max(abs(p.x),max(abs(p.y),abs(p.z)))));
}

void fragment() {
	vec3 ray = normalize(direction);
	vec3 face = 2.*step(vec3(0.),ray) - 1.;
	vec3 exit_t = (1.-face*entry) / max(abs(ray),vec3(.000001));
	float extent = max(0.,min(min(exit_t.x,exit_t.y),exit_t.z));
	float step_length = extent / 14.;
	vec3 step_vector = ray * step_length;
	vec3 p = entry + step_vector*.5;
	vec3 sun = vec3(.93,.86,-.24);
	vec3 cycle = vec3(seed*3.1-.00055*clock,seed*6.5+.00087*clock,seed*7.);
	vec3 scale = min(ratio,vec3(3.3))*mix(.381,.58,detail_lod);
	float depth = 0.;
	float lit = 0.;
	for (int sample_id=0;sample_id<14;sample_id++) {
		vec3 uv = scale*p + cycle;
		float den = density(p,uv);
		if (den > .003) {
			vec3 sunward = .216*sun/ratio;
			float upstream = density(p + sunward, uv + scale*sunward);
			float luminosity = .394 + .53*den - .608*upstream + .274*p.y + .097*p.x;
			float transmitted = (1.-depth)*(1.-exp(-step_length*den*6.64));
			lit += clamp(luminosity,.0,1.)*transmitted;
			depth += transmitted;
		}
		if (depth>.984) {break;}
		p += step_vector;
	}
	float luminosity = lit/max(depth,.002);
	float blue = smoothstep(.037,.36,altitude);
	vec3 base = mix(vec3(.791,.615,.671),vec3(.543,.626,.822),blue);
	vec3 rose = mix(vec3(1.,.782,.681),vec3(.919,.818,.861),blue);
	vec3 rim = mix(vec3(1.,.913,.767),vec3(.994,.964,.931),blue);
	vec3 air = mix(base,rose,smoothstep(.098,.53,luminosity));
	air = mix(air,rim,smoothstep(.51,.89,luminosity));
	ALBEDO = OUTPUT_IS_SRGB ? air : pow(air,vec3(2.2));
	ALPHA = smoothstep(.022,.991,depth) * mix(.578,.921,smoothstep(.01,.178,altitude));
}
