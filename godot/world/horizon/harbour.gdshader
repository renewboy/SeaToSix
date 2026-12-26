shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normals : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 trains[8];
varying float above_tide;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform bool boat = false;
uniform float clock;
uniform float wind;
varying vec3 local;
varying vec3 world;
varying vec3 normal_world;

void vertex() {
	local = VERTEX;
	if (UV.x == 1.) {
		float pressure = 1.0 + .22 * wind + .106 * sin(clock*2.12);
		VERTEX.z *= pressure + .06*sin(VERTEX.y*7. - 4.73*clock);
	} else if (UV.x == 2.) {
		VERTEX.z -= VERTEX.x * (.09+.15*wind) * sin(VERTEX.x*9.8 + clock*8.);
		VERTEX.y -= VERTEX.x * .082 * cos(VERTEX.x*7. + clock*7.2);
	}
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	normal_world = MODEL_NORMAL_MATRIX * NORMAL;
	above_tide = world.y + 1.;
	if (UV.x == 3.) {
		for (int i=0; i<8; i++) {
			vec4 w = trains[i];
			float s = sin(dot(w.xy,world.xz) - w.z*clock);
			above_tide -= w.w*(.83+.59*wind)*(s + .106*(2.*s*s-1.));
		}
	}
}

void fragment() {
	vec3 n = normalize(normal_world);
	if (dot(CAMERA_POSITION_WORLD - world, n) < 0.0) {n = -n;}
	vec2 xy = local.xy + .311 * local.z;
	float patch = texture(field,xy * (boat ? .13 : .022)).r - .5;
	float strokes = texture(field,xy * (boat ? vec2(.63,1.27) : vec2(.072,.122))).r - .5;
	float paper = texture(field,FRAGCOORD.xy * vec2(.007,.013)).r - .5;
	float sunlight = dot(n, normalize(vec3(.80,.65,-.40)));
	float glint = smoothstep(-.46,.84,sunlight + patch * .40 + strokes * .23);
	vec3 paint = COLOR.rgb;
	vec3 lit = mix(paint * vec3(.702,.781,.879),paint * vec3(1.18,1.08,.967) + vec3(.058,.039,.019),glint);
	vec3 rain = vec3(.045,.074,.115) * (1. - smoothstep(.18,.54,paint.b));
	lit += rain * (1.-glint);
	if (UV.x == 1.) {
		float shine = .38 + .31*sin(.93*local.y + local.x * 2.) + .31*sunlight;
		lit = mix(paint*vec3(.52,.655,.822),paint*vec3(1.17,1.046,.98),shine);
		lit *= .97 - .17 * smoothstep(1.29,3.83,local.y);
		float seam = fract(1.18 * local.y - .157 * abs(local.x));
		lit *= .95 + .086 * smoothstep(.0,.16,seam) * (1.-smoothstep(.48,1.,seam));
		lit += vec3(.083,.079,.058)*smoothstep(.856,.999,seam);
	}
	if (!boat && paint.g > .82 && paint.b < .563) {
		lit += vec3(.36,.31,.11);
	}
	lit += .066*patch + .048*strokes + .022*paper;
	if (UV.x == 4.) {
		vec2 ledge_uv = vec2(local.x,local.z-local.y) / 2.7;
		vec3 striation = texture(rock,ledge_uv).rgb;
		lit *= .62 + .91*striation;
		lit *= .81 + .19*smoothstep(-.72,.56,world.y);
	}
	if (UV.x == 3.) {
		// Triplanar projection in metres, preserving the handedness of each face.
		vec3 w = pow(abs(n),vec3(4.));
		w /= max(.001,w.x+w.y+w.z);
		vec3 s = sign(n);
		vec3 q = world / 2.7;
		vec2 u = vec2(-q.z*s.x, -q.y);
		vec2 v = vec2(q.x, q.z*s.y);
		vec2 t = vec2(q.x*s.z, -q.y);
		vec3 base = w.x*texture(rock,u).rgb + w.y*texture(rock,v).rgb + w.z*texture(rock,t).rgb;
		vec2 nx = texture(normals,u).rg*2.-1.;
		vec2 ny = texture(normals,v).rg*2.-1.;
		vec2 nz = texture(normals,t).rg*2.-1.;
		float rough = w.x*texture(roughness,u).r + w.y*texture(roughness,v).r + w.z*texture(roughness,t).r;
		vec3 dx = vec3(0.,nx.y,-s.x*nx.x);
		vec3 dy = vec3(ny.x,0.,-s.y*ny.y);
		vec3 dz = vec3(s.z*nz.x,nz.y,0.);
		vec3 stone = normalize(n + 1.28*(w.x*dx + w.y*dy + w.z*dz));
		vec3 sun = normalize(vec3(.80,.65,-.40));
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
		vec3 h = normalize(eye+sun);
		vec2 bed = vec2(world.x+.49*world.y,world.z-world.y);
		float fault = texture(field,bed*.21).r-.5;
		float growth = texture(field,bed*.63).r-.5;
		float algae = smoothstep(.029,.236, fault+.37*growth+.69*(.44-base.r))
			* (1.-smoothstep(-.86,-.17,world.y)) * smoothstep(-.24,.53,n.y);
		float wet = 1.-smoothstep(.02,.51,above_tide+fault*.36);
		float salt = smoothstep(.039,.12,above_tide) * (1.-smoothstep(.12,.28,above_tide));
		base = mix(base,vec3(.145,.212,.091)+growth*.14,algae*.94);
		base *= mix(vec3(.92,.968,1.12),vec3(.39,.54,.67),wet);
		float incidence = dot(sun,stone);
		float ao = .58 + .42*smoothstep(-.31,.83,stone.y);
		lit = ao*base*(vec3(.45,.521,.705) + vec3(.93,.755,.48)*max(0.,incidence));
		float coat = mix(.28+.57*rough,.12+.26*rough,wet);
		float shine = pow(max(0.,dot(stone,h)),mix(8.,103.,1.-coat));
		float fresnel = pow(1.-clamp(dot(eye,stone),0.,1.),3.);
		lit += wet*(.28+.68*fresnel)*vec3(.221,.327,.429);
		lit += vec3(1.,.849,.67)*shine*(.19+.95*wet);
		lit += salt * .13 * max(0.,.51+growth);
	}
	float distance_m = length(CAMERA_POSITION_WORLD - world);
	float haze = 1.-exp(-max(0.,distance_m-78.)*.0038);
	vec3 mist = mix(vec3(.493,.623,.748),vec3(.951,.794,.74),smoothstep(113.,512.,distance_m));
	mist += vec3(.069,.052,.045) * (1. - smoothstep(.0,5.3,world.y)) * smoothstep(115.,315.,distance_m);
	float surface = (1.-smoothstep(.14,3.9,world.y))*smoothstep(146.,276.,distance_m);
	lit = mix(lit,mist, .026 + haze*.775 + .097*surface);
	ALBEDO = OUTPUT_IS_SRGB ? lit : pow(max(lit,vec3(0.)),vec3(2.2));
}
