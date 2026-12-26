shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec2 weather;
varying vec3 room;
varying float kind;

void vertex() {
	room = VERTEX;
	kind = UV2.y;
	float t = weather.x;
	float phase = 1.79*t + room.z * 1.98 + room.x * 1.23;
	float gust = sin(phase + 1.26 * sin(t * 0.71 + 1.6 * room.y));
	float shake = cos(4.49*t - 4.0*room.x + 4.2*room.z);
	float sway = UV2.x * (0.44 + weather.y * 0.72);
	vec3 breeze = vec3(-0.78 + 0.71 * gust, 0.19 * shake, 0.42 * gust + 0.13 * shake);
	if (abs(kind - 3.0) < 0.1 || kind > 4.5) {
		breeze.z += 0.52 * sin(UV.x * 5.3 + room.y + 2.71 * t);
		breeze.y += 0.12 * sin(14.0 * UV.x + 3.1 * t + UV.y);
	}
	VERTEX += sway * breeze;
}

float grain(vec3 p) {
	p = fract(p * vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx + 33.33);
	return fract((p.x+p.y)*p.z);
}

void fragment() {
	vec3 base = COLOR.rgb;
	float grit = grain(floor(room * 92.0)) - 0.5;
	float highlight = 0.0;
	if (abs(kind-1.0) < 0.1 || abs(kind-2.0) < 0.1) {
		float petal = step(1.5,kind);
		float across = abs(UV.x - 0.5)*2.0;
		float rib = 1.0 - smoothstep(0.005,0.068,across);
		float branch = cos((UV.y - 0.135 * across) * 36.0);
		float veins = smoothstep(0.82,1.0,branch) * (1.0-across);
		float rim = smoothstep(0.72,1.0,across);
		float sun = 0.50 + 0.50 * sin(9.0 * room.z - 11.3 * room.y + 2.6 * cos(room.x * 6.0));
		base *= 0.85 + 0.16 * sun + 0.16 * UV.y + 0.07 * grit;
		base += vec3(0.15,0.10,0.036) * (rib + 0.33 * veins + rim * 0.88) * (1.0 - petal * 0.63);
		highlight = 0.056 + 0.108 * sun + 0.236 * petal + rim * 0.093;
		base += vec3(0.043, 0.034, 0.038) * petal;
	} else if (abs(kind-3.0) < 0.1 || kind > 4.5) {
		float seam = 1.0 - smoothstep(0.0,0.053,min(UV.x,1.0-UV.x));
		float edge = smoothstep(0.70,0.72,UV.y) - smoothstep(0.89,0.91,UV.y);
		if (abs(kind-5.0) < 0.1) {
			float navy = smoothstep(-0.2,0.75,sin(34.0*UV.y)) * smoothstep(0.14,0.19,UV.y);
			base = mix(base,vec3(0.24,0.42,0.53),navy * 0.83);
		} else if (abs(kind-6.0) < 0.1) {
			base = mix(base,vec3(0.34,0.53,0.62),edge * 0.49);
			base -= 0.19 * smoothstep(0.92,0.945,UV.y);
		} else if (abs(kind-7.0) < 0.1) {
			float threads = step(0.0,sin(UV.y * 29.0)) + step(0.0,sin(UV.x * 31.0));
			base = mix(base,vec3(0.75,0.28,0.21),threads * 0.29);
		}
		base *= 0.878 + 0.065 * sin(UV.x * 21.3 + UV.y) - 0.089 * seam;
		base += vec3(0.043, 0.006, -0.063);
		highlight = 0.222;
	} else if (abs(kind-4.0) < 0.1) {
		vec2 pos = UV*2.0-1.0;
		float r = length(pos);
		float aa = clamp(fwidth(r),0.017,0.25);
		float ring = 1.0-smoothstep(0.012,0.016+aa,abs(mod(r,0.132)-0.066));
		float spoke = 1.0 - smoothstep(0.01,0.024+aa,min(abs(pos.x),abs(pos.y)));
		float blade = smoothstep(0.13,0.61,cos(4.0*atan(pos.y,pos.x)+4.2*r));
		vec3 motor = vec3(0.142,0.178,0.209) + blade * vec3(0.116,0.122,0.114);
		float grate = max(max(0.60*ring,spoke),1.0-smoothstep(0.16,0.19,r));
		motor = mix(motor,base*0.88,grate);
		base = mix(motor,base,smoothstep(0.86,0.86+aa,r));
	} else {
		base *= 0.991 + 0.062 * grit;
	}
	ALBEDO = base;
	EMISSION = base * highlight;
	ROUGHNESS = 0.86;
}
