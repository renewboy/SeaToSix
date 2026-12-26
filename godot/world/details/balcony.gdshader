shader_type spatial;
render_mode cull_disabled;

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
	float glaze = 0.0;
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
	} else if (abs(kind-8.0) < 0.1) {
		float band = smoothstep(0.74,0.78,UV.y) - smoothstep(1.01,1.05,UV.y);
		float slip = 0.89 + 0.11 * sin(34.0 * UV.y + 0.18 * sin(UV.x*TAU));
		float petals = 0.94 + 0.047*sin(UV.x*TAU*10.0);
		float inlay = 1.0-smoothstep(0.014,0.031,abs(UV.y-petals));
		base *= 0.93 + 0.064 * slip + 0.085 * grit;
		base = mix(base, vec3(0.91,0.85,0.69), (0.22 + 0.58*inlay) * band);
		float rim = smoothstep(1.16,1.25,UV.y);
		float marks = 0.5 + 0.5*sin(UV.y*101.0 + sin(UV.x*TAU*3.0));
		float kiln = grain(floor(room*365.0)) - 0.5;
		glaze = 0.44 + 0.35*rim + 0.22*marks + 0.12*kiln;
		base *= 0.965 + 0.045*marks + 0.094*kiln;
		vec2 stamp = vec2(fract(UV.x*10.0+0.49)-0.5,(UV.y-0.842)*2.7);
		float dotwork = 1.0-smoothstep(0.065,0.113,length(stamp));
		float stripe = 1.0-smoothstep(0.005,0.016,abs(UV.y-0.762));
		base = mix(base, vec3(0.39,0.19,0.125),0.42*(dotwork+stripe));
		base *= 0.86+0.14*smoothstep(0.19,0.49,UV.y);
		highlight = 0.05 + 0.07*rim + 0.13*pow(1.0-clamp(abs(dot(VIEW,NORMAL)),0.0,1.0),3.0);
	} else {
		base *= 0.991 + 0.062 * grit;
	}
	ALBEDO = base;
	EMISSION = base * highlight;
	ROUGHNESS = 0.86 - 0.45*glaze;
	SPECULAR = 0.066 + 0.25*glaze;
}
