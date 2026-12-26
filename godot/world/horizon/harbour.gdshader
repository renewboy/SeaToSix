shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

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
	lit += .101*patch + .087*strokes + .049*paper;
	float distance_m = length(CAMERA_POSITION_WORLD - world);
	float haze = smoothstep(77.,512.,distance_m);
	vec3 mist = mix(vec3(.557,.648,.784),vec3(.922,.743,.716),smoothstep(237.,601.,distance_m));
	lit = mix(lit,mist, .045 + haze*.755);
	ALBEDO = OUTPUT_IS_SRGB ? lit : pow(max(lit,vec3(0.)),vec3(2.2));
}
