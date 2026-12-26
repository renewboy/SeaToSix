shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D field : repeat_enable, filter_linear_mipmap;
// Six directional wave trains. The cutter samples the same surface at bow and stern.
uniform vec4 trains[6];
uniform float clock;
uniform float wind;
uniform vec4 keel;

varying vec3 world;
varying vec2 slope;
varying float compression;

float wash(float x) { return exp(-x*x); }

void vertex() {
	// Spend the tessellation at the entrance to the harbour.
	float v = .5 - VERTEX.z;
	float d = 67.5 + 53. * v / (1. - .935*v);
	float u = VERTEX.x;
	vec2 p = vec2(u*d*(.445 + 5.96*u*u),-d);
	float swell = 0.;
	vec2 steep = vec2(0.);
	vec2 orbit = vec2(0.);
	float drag = 0.;
	for (int j = 0; j < 6; j++) {
		vec4 w = trains[j];
		float phase = dot(p,w.xy) - clock*w.z;
		float a = w.w * (.83 + .59*wind);
		float s = sin(phase);
		float c = cos(phase);
		swell += a * (s + .106 * (2.*s*s - 1.));
		steep += w.xy * (a*c*(1. + .424*s));
		orbit += .47 * a * c * normalize(w.xy);
		drag += a * length(w.xy) * s;
	}
	world = vec3(p.x+orbit.x, -1.+swell, p.y+orbit.y);
	VERTEX = world;
	slope = steep * (1. + .67*drag);
	compression = drag;
}

void fragment() {
	vec2 p = world.xz;
	vec3 to_eye = CAMERA_POSITION_WORLD - world;
	float distance_out = to_eye.z;
	float far = smoothstep(48.,320.,distance_out);
	float washout = smoothstep(140.,708.,distance_out);
	vec2 current = vec2(.082,.27) * clock;
	vec2 xy = p - current;
	float deep = texture(field, p * .0049 + clock * vec2(.00032,-.00053)).r - .5;
	float broken = texture(field, xy * vec2(.017,.021) + deep * .011).r - .5;
	vec2 ripples = p + vec2(.29,-.35) * clock + .23 * slope.yx;
	float short_swell = texture(field,ripples * vec2(.033,.046)).r - .5;
	float grain = texture(field,(xy + broken*.37) * vec2(.092,.079)).r - .5;
	float bristle = texture(field,FRAGCOORD.xy * vec2(.004,.012)).r - .5;
	float tint = .078 * bristle + .067 * grain + .084 * broken;
	vec2 micro = vec2(short_swell + .47*grain, broken + .51*grain);
	vec3 n = normalize(vec3(-slope.x + .32*micro.x, 1., -slope.y + .36*micro.y));
	vec3 view = normalize(to_eye);
	// The dark face of a swell carries indigo. Ripples break up the reflected sky.
	float swell = world.y + 1.;
	float ink = .55 + .39*deep + .52*broken + .33*short_swell + .54*compression;
	ink += .40 * swell - 1.51*n.z + tint;
	vec3 blue = mix(vec3(.098,.275,.392),vec3(.17,.455,.579),smoothstep(.04,.55,ink));
	blue = mix(blue,vec3(.46,.70,.771),smoothstep(.48, .97,ink));
	float sea_glass = smoothstep(-.14,.34, swell + .47*deep + short_swell*.25);
	vec3 jade = mix(vec3(.119,.412,.492),vec3(.407,.723,.672),sea_glass);
	vec3 water = mix(blue,jade,.52 * sea_glass * (1.-.82*far));
	water += tint + vec3(.044,.069,.067)*smoothstep(.12,.48,compression + .52*broken);
	water = mix(water,vec3(.331,.578,.711),.52*far);
	// A broad apricot wash underneath the small facets reflecting the low sun.
	float path = (-to_eye.x/distance_out - .016) + .014*deep + .021*short_swell;
	float track = wash(path * mix(14.,24.,far));
	float halo = wash(path * mix(6.6,12.4,far));
	float light = .5 + .92 * broken + .69*short_swell + .55*grain + .94*n.z;
	float sheen = smoothstep(.13, .88, light);
	water = mix(water,vec3(.981,.752,.534),halo*(.085+.15*sheen) + track*.14);
	vec3 sun = normalize(vec3(.019,.161,-1.));
	vec3 half_way = normalize(sun+view);
	float facet = max(0.,dot(n,half_way));
	float shine = pow(facet, 132.) * (.64 + .42*sheen);
	float sparkle = smoothstep(.62,.996,light + .28*shine);
	float dazzle = track * (.15+.72*shine+.39*sparkle) + .383*halo*sparkle;
	water = mix(water,vec3(1.,.831,.544),smoothstep(.14,.71,dazzle));
	water = mix(water,vec3(1.,.989,.864),smoothstep(.692,.921,dazzle + .13*grain));
	// Narrow broken bands of reflected headlands and masonry around the pier.
	float t = (p.y+176.);
	float pier_x = -to_eye.x * (176.+CAMERA_POSITION_WORLD.z)/distance_out + .63*broken + .64*short_swell;
	float pier = smoothstep(-.7, 1.,t) * (1.-smoothstep(2., 29.,t));
	float wall = (1.-smoothstep(-6.5,-5.7,pier_x)) * pier;
	water = mix(water,vec3(.158,.328,.438), wall*(.38 + .64*broken));
	float beacon = pier * wash((pier_x+7.35) * .91) * smoothstep(.008,.34,broken + .31*grain);
	water = mix(water,vec3(.873,.689,.566),beacon*.82);
	float headland = smoothstep(169.,215.,-p.y) * smoothstep(.025,.075,abs(path));
	water = mix(water,vec3(.24,.436,.568),headland*(.384 + .34*broken));
	// Breaking crests and specks of lather disperse along the wave.
	float breaking = compression + .22*broken + .16*short_swell;
	float surf = smoothstep(.162,.262,breaking);
	float spume = smoothstep(.043,.24,grain + .58*short_swell + .34*bristle);
	float foam = surf * (.31+.67*spume) * (1.-far);
	// Narrow wind-blown fragments catch along the sunward tips of the crests.
	float spray = smoothstep(.115,.254,compression + .05*short_swell);
	float bubbles = smoothstep(.102,.257,grain + .38*bristle - .19*broken);
	foam += spray * bubbles * (.42 + .34 * wind) * (1.-far);
	float stones = (1. - smoothstep(.3, 2.5,abs(p.y+173.6 + .8*broken))) * wall;
	foam += stones * smoothstep(-.21,.13,grain + short_swell);
	water = mix(water,vec3(.883,.951,.89),min(1.,foam));
	water = mix(water,vec3(.782,.806,.834),.86 * washout);
	// The keel's reflected silhouette bends and breaks against the chop.
	vec2 delta = p - keel.xy;
	float shift = -to_eye.x * (CAMERA_POSITION_WORLD.z-keel.y) / distance_out
			- (keel.x - CAMERA_POSITION_WORLD.x);
	float smear = shift - .32 + broken*2.52 + short_swell*1.79 + grain*2.;
	float hull = wash(smear*.49) * (1.-smoothstep(0.,5.,delta.y)) * smoothstep(-.8,.32,delta.y);
	water = mix(water,vec3(.162,.211,.284),hull*(.72+.24*grain));
	float sail = (1.-smoothstep(.14,1.75,abs(smear) + .061*delta.y)) * smoothstep(2.,5.,delta.y);
	sail *= (1.-smoothstep(14.,26.,delta.y)) * smoothstep(-.27,.28,grain + broken + short_swell);
	water = mix(water,vec3(.986,.83,.672),sail*.68);
	float aft = -dot(delta,keel.zw);
	float outboard = abs(dot(delta,vec2(-keel.w,keel.z)));
	float bow = smoothstep(-2.2,.13,aft) * (1. - smoothstep(5.,14.,aft));
	float edge = outboard - .21*aft - .67 + .34*short_swell + .237*grain;
	float train = wash(edge*3.97) + .35*wash((edge+.43)*5.);
	float churn = (1.-smoothstep(.28,1.39,outboard)) * smoothstep(.33,2.6,aft) * spume;
	float wake = (train * (.75 + .66*broken) + .79*churn) * bow;
	water = mix(water,vec3(.992,.961,.861),min(1.,wake));
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(max(vec3(0.),water),vec3(2.2));
}
