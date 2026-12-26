shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fabric_bump : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 span;
uniform vec2 pins;
uniform float seed_phase;
uniform vec3 curl;
uniform bool kerchief;
uniform vec2 inside_edges;
uniform float title_ink = 1.0;
uniform vec2 opening;
uniform sampler2D courtyard : source_color, hint_default_transparent, filter_linear, repeat_disable;
uniform sampler2D sewing : filter_linear, repeat_disable;
#include "res://cloth/diffusion.gdshaderinc"
uniform sampler2D shoal : source_color, hint_default_transparent, filter_linear, repeat_disable;
uniform vec3 air; // time, wind pressure, top sag
uniform vec2 tug;
uniform vec3 wave;
uniform float tide;
uniform bool pulled_in = false;
uniform float gather_amount = 0.;
uniform float shoreline;

varying vec3 surface_normal;
varying vec2 on_stage;
varying float billow;

float square(float f) {
	return f * f;
}

// Unevenly gathered fabric under a peg. Ridges spread with distance from the jaw.
float pleats(vec2 delta, float phase) {
	float r = length(delta);
	float taper = (1.0 - exp(-11.0 * r)) * exp(-3.34 * r);
	float angle = delta.x / (0.101 + r + 0.43 * delta.y);
	float a = 24.4 * angle - 4.9 * r + phase + 0.68 * sin(6.5 * angle + phase);
	return taper * (0.031 * sin(a) + smoothstep(0.045, 0.20, r) * (0.008 * sin(1.91 * a + phase + 1.0) + 0.005 * sin(2.87 * a)));
}

vec3 drape(vec2 uv) {
	float u = uv.x;
	float v = uv.y;
	float q = (u - 0.04) / 0.92;
	float sag = 4.0 * q * (1.0 - q);
	float slope = mix(pins.x, pins.y, q);
	float phase = seed_phase + air.x * 1.66;
	float twist = 5.7 * v - 2.25 * u - phase + 0.54 * sin(phase * 0.71 + u * 4.2);
	float flap = 12.3 * u + 2.3 * sin(u * 4.3 + seed_phase + v) + phase - 3.9 * v;
	float tip = 24.2 * u + seed_phase - v * 3.0 + air.x * 2.72;
	float v2 = v * v;
	float lift = air.y * (0.62 + 0.38 * sin(flap * 0.51));
	float x = u + v * (-0.028 - 0.085 * air.y + 0.025 * sin(twist) + 0.012 * sin(2.24 * twist + u));
	x += v2 * (0.012 * sin(flap) + 0.015 * (u - 0.5));
	float y = slope * (1.0 - 0.53 * v) + 0.994 * v;
	float arc_slack = air.z - 0.023 * sin(4.2 * u - phase * 0.39) + 0.006 * sin(tip);
	y += (max(0.0, sag) * arc_slack + abs(min(0.0, sag)) * 0.11) * (1.0 - v) * (1.0 - v);
	y += v2 * (-0.063 * lift + 0.024 * sin(flap) + 0.008 * sin(tip) + 0.013 * sin(twist));

	// The hem winds around a moving axis. Once it passes 90 degrees, the reverse is visible.
	float grip = v2 * exp(-square((u - 0.5) * (1.6 + 2.7 * v2)));
	float bend = (u - curl.x - 0.087 * sin(phase * 0.61)) / curl.y;
	float roll = exp(-bend * bend) * (0.65 + 0.39 * air.y);
	float hem_wave = 0.5 + 0.5 * sin(17.5 * u + 1.5 * sin(5.42 * u + seed_phase) + phase * 0.76);
	float width = 0.028 + roll * curl.z + 0.049 * hem_wave;
	width *= 1.0 - min(0.77, length(tug) * 0.018) * grip;
	float radius = width / (1.07 + 1.77 * roll + 0.68 * hem_wave);
	float free_end = max(0.0, v - 1.0 + width);
	float arc = free_end / radius;
	y += sin(arc) * radius - free_end;
	if (kerchief) {
		y += v2 * v2 * (0.008 - 0.008 * cos(u * TAU * 16.0));
	}
	vec2 xy = span * vec2(x, y);
	xy += tug * grip;
	float swell = wave.z * v * (0.36 + 0.64 * v) * exp(-1.65 * square((xy.x - wave.x) / max(1.0, wave.y)));
	xy.y -= swell;
	// The pinch travels toward the viewer. Loose cotton still hangs below the fingers.
	float hoist = min(0.36 * span.y, max(0.0, -tug.y)) * grip;
	float lip = 8.4 * (1.0 - v) * v2 * v2;
	xy.y += lip * hoist;

	// Wind lifts the belly. The compressed selvage curls away from the free edge.
	float z = (0.061 + 0.112 * air.y) * sin(v * 2.52) * (0.63 + 0.37 * sag);
	z += 0.052 * sin(twist * 0.89 + 2.3 * u) * v + 0.012 * sag * cos(twist);
	z += (0.009 + 0.019 * v2) * (sin(flap + 0.8) - 0.46 * sin(tip - 1.0));
	float fold = 24.4 * u - 6.8 * v + 1.77 * sin(5.3 * u + 1.6 * v + seed_phase) + 0.82 * sin(twist);
	z += 0.009 * sin(fold + sin(v * 2.3 + phase)) + 0.0038 * sin(1.84 * fold + 7.4 * v + 0.8 * sin(phase));
	z += 0.012 * sin(19.2 * v + 7.8 * u + 0.83 * sin(twist) - phase) * (0.12 + v2);
	z += pleats(vec2(u - 0.04, v), seed_phase + v * sin(twist));
	z += pleats(vec2(0.96 - u, v), seed_phase + 1.4 + v * cos(twist));
	z += min(1.0, length(tug) * 0.014) * pleats(vec2(u - 0.5, 1.0 - v), seed_phase);
	z += 0.014 * sin(54.0 * (v - 0.21 * sag) - 1.35 * sin(4.7 * u + phase * 0.41)) * exp(-8.5 * v);
	z += 0.0042 * sin(uv.x * 54.4 + 3.3 * sin(twist * 0.4 + 6.1 * uv.x) - 13.0 * v) * (0.48 + v * 0.52);
	z += 0.015 * sin(24.0 * v - 5.3 * u + phase) * exp(-8.6 * abs(sag));
	z *= smoothstep(0.0, 0.14, v + abs(sag));
	z += radius * (1.0 - cos(arc)) * span.y / span.x;
	float taut = smoothstep(0.024, 0.16, hoist / span.y) * smoothstep(0.60, 0.90, v);
	z = mix(z, 0.043 + 0.007 * sin(19.0 * u + phase) + 0.322 * (v - 0.70), 0.83 * taut);
	float depth = span.x * z + 0.28 * swell + 0.25 * length(tug) * grip + 0.27 * hoist * v2;
	float at_peg = length(vec2(min(abs(uv.x-.04),abs(uv.x-.96)),v)*span);
	depth *= smoothstep(6.0,23.0,at_peg);
	float limit = depth > 0.0 ? (kerchief ? 76.0 : 145.0) : (kerchief ? 36.0 : 93.0);
	if (pulled_in) {
		// Both pegs travel on the same line. The free hem lags behind them
		// as the wet fabric folds into a concertina.
		xy.x -= gather_amount*(.79*span.x*u+103.*sin(PI*gather_amount)*v);
		xy.y += gather_amount*v*(12.*cos(TAU*7.*u)-58.);
		depth += gather_amount*sin(TAU*7.*u)*22.*smoothstep(.0,.11,v);
	}
	return vec3(xy, limit * tanh(depth / limit));
}

void vertex() {
	vec3 p = drape(UV);
	vec3 dx = drape(UV + vec2(0.001, 0.0)) - p;
	vec3 dy = drape(UV + vec2(0.0, 0.001)) - p;
	surface_normal = normalize(cross(dx,dy));
	billow = p.z;
	VERTEX = p * vec3(0.01, -0.01, 0.01);
	on_stage = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy * vec2(100.0, -100.0);
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 r = fract(p);
	r = r * r * (3.0 - 2.0 * r);
	return mix(mix(hash(i), hash(i + vec2(1,0)), r.x),
			   mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), r.x), r.y);
}

float thread(float d, float w) {
	return 1.0 - smoothstep(w * 0.36, w + 0.46, abs(d));
}

// Crossed wavefronts are compressed by a shallow travelling surface.
float ripple(vec2 at) {
	vec2 p = at * vec2(0.040, 0.061) + vec2(0.45,-0.23) * air.x;
	p += vec2(0.48,-0.38) * sin(p.y * 0.81 + p.x * 0.48 + air.x * 1.13);
	p += 0.45 * sin(1.14 * p.yx - air.x * 0.72);
	vec2 w = sin(p + 1.20 * sin(p.yx * vec2(1.06, 0.92) + air.x * 0.58));
	vec2 rays = abs(w + 0.13 * cos(p.yx * 2.57) - 0.14);
	float line = min(rays.x, rays.y);
	float path = max(rays.x, rays.y);
	return (0.22 * exp(-4.8 * line) + 0.78 * exp(-14.2 * line)) * (1.1 - 0.8 * path);
}

// A small running-stitch fish in faded vermilion on the handkerchief.
vec3 embroidery(vec2 uv, vec3 cotton, float light, float fleck) {
	vec2 p = (uv - vec2(0.694,0.682)) * vec2(226.0,183.0);
	p = vec2(0.927*p.x - 0.375*p.y, 0.375*p.x + 0.927*p.y);
	p.y += 0.005 * p.x * (p.x + 3.4) + 0.43 * fleck;
	float body = (length(p / vec2(17.1,9.6)) - 1.0) * 10.0;
	float fin = (length((p - vec2(-4.8,-8.6)) / vec2(6.24,3.65)) - 1.0) * 4.0;
	float foot = (length((p - vec2(-1.6,8.4)) / vec2(4.8,3.0)) - 1.0) * 4.0;
	float tail = max(abs(p.y + 0.7) + 0.69 * (p.x + 11.6), -p.x - 20.6 - 0.45 * abs(p.y + 0.7));
	float outline = min(min(fin,foot),min(body,tail));
	float border = 1.0 - smoothstep(-0.64,0.67,outline);
	float running = 0.5 + 0.5 * sin(2.9 * (p.y + 0.22 * p.x) + fleck * 0.4);
	vec3 silk = mix(vec3(0.67,0.172,0.090),vec3(0.98,0.395,0.18),running);
	silk *= 0.63 + 0.4 * light;
	silk += vec3(0.055,0.036,0.018) * fleck;
	float cheek = thread(length((p - vec2(17.2,-0.4)) * vec2(0.83,1.0)) - 10.3, 0.63);
	float eye = thread(length(p - vec2(10.7,-1.8)), 1.06);
	float scale = thread(length(vec2(mod(p.x - 1.0,4.1)-2.05, p.y * 0.43)) - 1.7, 0.57);
	scale *= 1.0 - smoothstep(2.2, 9.4, abs(p.x + 4.0));
	silk += vec3(0.25, 0.19, 0.155) * max(cheek, 0.85 * scale);
	silk = mix(silk, vec3(0.994,0.9,0.6), eye);
	vec3 thread_color = mix(cotton,silk,0.933 * border);
	float bubbles = max(thread(length(p-vec2(23.0,0.0))-1.8,0.61), thread(length(p-vec2(28.0,-3.2))-1.13,0.63));
	return mix(thread_color, silk, bubbles * 0.69);
}

// Diffuse only the projected whale on the last few centimetres of each
// facing hem. Sample premultiplied colour so transparent texels add no halo.
vec4 whale_ink(vec2 at, vec2 tex, float nap) {
	if (presence <= .001) return vec4(0.);
	vec2 uv = (at-whale_bounds.xy)/whale_bounds.zw;
	if (any(lessThan(uv,vec2(0.))) || any(greaterThan(uv,vec2(1.)))) return vec4(0.);
	vec4 ink = texture(whale,uv);
	vec2 sides = mix(vec2(999.),vec2(tex.x,span.x-tex.x),inside_edges);
	float dist = min(sides.x,sides.y);
	if (kerchief) dist = min(dist,min(tex.y,span.y-tex.y));
	// The entire print softens towards a seam, including where the
	// fabrics overlap. The stitches and the embroidered fish stay sharp.
	float gap = tex.x < span.x*.5 ? opening.x : opening.y;
	float feather = kerchief ? 26. : mix(40.,49.,gap);
	float fog = 1.-smoothstep(0.,feather,dist+2.2*nap);
	if (fog > .001) {
		ink = mix(ink,diffuse_whale(uv,4.+13.*fog),fog);
		ink.rgb = mix(ink.rgb,ink.rgb*.80+vec3(.146,.177,.179)*ink.a,fog);
		ink *= 1.-.159*fog;
	}
	return ink*presence;
}

void fragment() {
	vec2 tex = UV * span;
	vec2 grain_uv = tex*0.00284;
	vec2 slope_tex = texture(fabric_bump,grain_uv).xy - 0.5;
	vec3 n = normalize(surface_normal + vec3(slope_tex,0.)*.76);
	float fibre_tint = texture(fabric,grain_uv).r - 0.697;
	vec2 edge = min(UV, vec2(1.0) - UV) * span;
	vec2 cloth = tex + seed_phase * 293.0;
	float fibers = wash(cloth * vec2(0.91, 0.11)) + wash(cloth * vec2(0.13, 1.13)) - 1.0;
	vec2 bias = vec2(cloth.x - 0.43 * cloth.y, cloth.y + 0.26 * cloth.x);
	float impasto = wash(bias * vec2(0.079, 0.043)) - 0.5;
	float nap = wash(cloth * 0.42) - 0.5;
	float fleck = wash(bias * vec2(0.21, 0.079) + impasto) - 0.5;
	// The broad diffuse sky is cool. Sun passes through from upstage right.
	float slope = 0.59 * n.x + 0.48 * n.y;
	float raking = 0.66 * UV.x + 0.34 * UV.y;
	float spill = smoothstep(0.21, 0.91, raking - 0.17 * sin(UV.y * 3.5 + seed_phase));
	float paper = 0.083 * impasto + 0.016 * nap + 0.052 * fleck;
	float grain = UV.x * 0.81 + UV.y * 0.52 + seed_phase * 0.042 - 0.14 * n.y;
	float ray = smoothstep(0.34, 0.79, sin(grain * 19.2 + 0.22 * air.x) + 0.31 * impasto);
	float light = clamp(0.429 + 0.210 * spill + slope + paper + 0.061 * ray, 0.0, 1.0);
	float lit = smoothstep(0.106, 0.863, light);
	vec3 shade = vec3(0.648, 0.604, 0.638);
	vec3 ivory = vec3(0.988, 0.863, 0.739);
	vec3 cotton = mix(shade, ivory, lit);
	cotton += vec3(0.050, 0.092, 0.116) * smoothstep(0.64, 1.0, light);
	cotton += vec3(0.018, 0.031, 0.056) * (1.0 - spill);
	cotton += 0.026 * impasto + 0.021 * nap + ray * vec3(0.037, 0.026, 0.013);
	// Light catches the turned edge and is muted through the two overlapping layers.
	float catch_dist = length(vec2(min(abs(UV.x-.04),abs(UV.x-.96))*span.x+1.65,UV.y*span.y-5.0));
	cotton *= 1.0-.37*(1.-smoothstep(3.2,12.,catch_dist));
	float reverse = 1.0 - smoothstep(-0.19, 0.12, n.z);
	cotton = mix(cotton, vec3(0.804, 0.702, 0.679) + vec3(0.131, 0.110, 0.083) * slope + paper * 0.69, reverse);
	float glint = smoothstep(0.43, 0.76, abs(slope) + paper) * smoothstep(0.0, 0.53, n.z);
	cotton += vec3(0.144,0.115,0.083) * glint;
	float edging = smoothstep(0.64, 0.86, 1.0 - abs(n.z) + paper * 0.2);
	cotton += vec3(0.114,0.069,0.037) * edging;
	float contour = min(edge.x, edge.y);
	float selvedge = min(edge.x - 7.0, edge.y - 10.0);
	float running = edge.x - 7.0 < edge.y - 10.0 ? tex.y : tex.x;
	float stitch = smoothstep(-0.85, 0.3, sin(1.63 * running + nap));
	cotton *= 0.926 + 0.074 * smoothstep(-1.0, 1.0, selvedge);
	cotton += vec3(0.246, 0.198, 0.16) * thread(contour - 1.35, 1.72);
	cotton += 0.123 * thread(selvedge + 1.1, 0.84);
	cotton -= 0.107 * thread(selvedge, 0.68) * (0.54 + 0.46 * stitch);
	cotton -= 0.056 * thread(contour - 3.0, 0.58) * stitch;
	if (pulled_in) {
		float bands = max(thread(contour-16.,2.2),thread(contour-23.,.93));
		cotton *= vec3(.895,.964,.98);
		cotton = mix(cotton,vec3(.19,.43,.54)*(.72+light*.49),bands*.75);
	}
	if (kerchief) {
		float petals = thread(selvedge + 3.0 + 1.45 * sin(0.76 * running), 0.84);
		float border = max(petals, thread(selvedge - 2.1, 0.89) * stitch);
		cotton = mix(cotton, vec3(0.84, 0.35, 0.18) * (0.7 + light * 0.3), border * 0.57);
	}
	// Project the swimmers first. Both kinds of needlework sit above the dye,
	// using the same material coordinates as the scalloped hem.
	vec2 sea = on_stage + (vec2(n.x, n.y)*1.85 + vec2(0.008,-0.014)*billow);
	vec4 fish = texture(shoal,sea/vec2(1600.0,900.0));
	vec4 shadow = fish + (1.-fish.a)*whale_ink(sea,tex,nap);
	vec3 blue = shadow.rgb/max(shadow.a,0.03);
	float highlights = smoothstep(0.51,1.0,dot(blue,vec3(0.24,0.66,0.10)));
	vec3 wash_blue = blue*(0.76+0.39*light)+vec3(0.038,0.058,0.069);
	blue = mix(wash_blue,blue,highlights);
	if (kerchief) {
		vec2 inset = (UV - vec2(0.08,0.080)) / vec2(0.84,0.572);
		float lettering = title_ink * texture(sewing, inset).a;
		float relief = texture(sewing, inset+vec2(0.003,0.003)).a - texture(sewing, inset-vec2(0.003,0.003)).a;
		float floss = 0.5 + 0.5 * sin((tex.x + 0.31*tex.y) * 2.77 + 0.23 * fleck);
		vec3 indigo = vec3(0.035, 0.166, 0.24) * (0.74 + light*0.55) + 0.099 * floss - 0.082*relief;
		cotton = mix(cotton,indigo,lettering);
		cotton = embroidery(UV,cotton,light,fleck);
		vec3 thread_glint = vec3(.756,.917,.931)*(.85+.14*floss) - relief*.13;
		blue = mix(blue,thread_glint,lettering*.88);
		blue = embroidery(UV,blue,light,fleck);
	}

	// A dye bath travelling along the cotton. The brightest thread is the wave front.
	if (shoreline > 0.01) {
		float lead = on_stage.x - (MODEL_MATRIX[3].x * 100.0 + wave.x);
		float crest = exp(-square(lead / 124.0));
		float air_wave = sin(on_stage.x * 0.022 - air.x * 1.61);
		float lip = 0.71 - 0.23 * crest + 0.035 * air_wave + 0.015 * n.y;
		float y = UV.y - lip + impasto*0.041 + 0.012*fleck;
		float body = smoothstep(-0.08,0.16,y)*(1.0-smoothstep(0.91,1.0,UV.y));
		vec3 pigment = mix(vec3(0.026,0.38,0.59),vec3(0.36,0.86,0.88),light);
		float flow = ripple(sea * vec2(0.74,1.72) + n.xy * 4.0);
		pigment += (vec3(0.7,0.61,0.38)*flow+0.083*impasto);
		cotton = mix(cotton, pigment, shoreline*body*(0.65+0.35*crest));
		cotton += shoreline*vec3(0.23,0.26,0.23) * (0.7+fleck)*exp(-abs(y)*85.0);
	}
	vec3 dye = mix(cotton, blue, shadow.a * 0.807);
	float caustic = ripple(sea + n.xy * 6.3);
	dye += tide * (1.0 - 0.66 * shadow.a) * vec3(0.175,0.293,0.241) * caustic;
	// A little of the sunlit wall is visible through a single thickness of cotton.
	vec2 yard_uv = (on_stage - vec2(800.0,450.0) + 2.3 * n.xy) / (vec2(1600.0,900.0));
	vec2 dims = vec2(textureSize(courtyard,0));
	yard_uv *= vec2(1600.,900.)*min(dims.x/1600.,dims.y/900.)/dims;
	vec4 wall = texture(courtyard, yard_uv + vec2(0.5));
	float transmission = dot(wall.rgb,vec3(0.25,0.64,0.11)) - 0.51;
	vec3 transmitted = vec3(1.01,1.0,0.955) * transmission;
	float thin = (0.086 + 0.037 * lit) * (1.0 - 0.72 * reverse) * (0.4 + 0.6 * smoothstep(0.0, 3.0, selvedge));
	dye += thin * (wall.a * transmitted);
	dye += fibers * 0.017 + fibre_tint*1.29 + (hash(floor(cloth * 1.1)) - 0.5) * 0.009;
	ALBEDO = clamp(dye, vec3(0.0), vec3(1.0));
}
