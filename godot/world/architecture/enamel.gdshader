shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "reflection.gdshaderinc"
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 plank;
varying vec3 room;
varying vec3 surface;
varying vec3 n_world;

void vertex() {
	plank = VERTEX;
	room = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	n_world = normalize((MODEL_MATRIX * vec4(NORMAL,0.0)).xyz);
	surface = VERTEX / 0.86;
	surface.xz = mat2(vec2(cos(0.56),sin(0.56)),vec2(-sin(0.56),cos(0.56))) * surface.xz;
}

float stroke(float x, float a, float aa) {
	return 1.0 - smoothstep(a-aa, a+aa, abs(x));
}

float leaf(vec2 q, vec2 axis, float aa) {
	vec2 p = vec2(dot(q,axis),dot(q,vec2(-axis.y,axis.x))) / dot(axis,axis);
	return stroke(p.y-0.02+0.051*cos(p.x*3.1), max(0.0,0.37*(1.0-p.x*p.x)), aa/length(axis))
		* (1.0-smoothstep(0.76,1.1,abs(p.x)));
}

vec3 plum(vec3 paint, vec2 q, float aa, float turn) {
	float r = length(q);
	float a = atan(q.y,q.x+0.00001) + turn;
	float edge = 0.77 + 0.206*cos(5.0*a) + 0.022*sin(14.0*a);
	vec3 petal = mix(vec3(1.0,0.67,0.36),vec3(1.0,0.957,0.77),smoothstep(0.12,0.53,r));
	paint = mix(paint,petal,stroke(r,edge,aa));
	paint = mix(paint,vec3(0.73,0.23,0.06),stroke(r,0.125,aa));
	return mix(paint,vec3(1.0,0.84,0.29),stroke(r-0.239,0.063,aa)*smoothstep(-0.01,0.33,sin(a*9.0)));
}

vec3 transfer(vec2 q, float aa, vec3 paint) {
	float stem = stroke(q.y - 0.45*q.x + 0.012*cos(24.0*q.x), 0.0025, aa);
	stem *= 1.0-smoothstep(0.092,0.13,abs(q.x));
	paint = mix(paint,vec3(0.87,0.80,0.39),stem);
	float jade = leaf(q-vec2(-0.031,-0.026),vec2(-0.025,-0.031),aa);
	jade += leaf(q-vec2(0.018,-0.04),vec2(0.022,-0.016),aa);
	jade += leaf(q-vec2(0.074,0.012),vec2(0.028,-0.009),aa);
	jade += leaf(q-vec2(-0.075,0.004),vec2(-0.017,0.021),aa);
	jade += leaf(q-vec2(0.093,0.039),vec2(0.014,0.02),aa);
	paint = mix(paint,vec3(0.34,0.69,0.52),min(1.0,jade));
	paint = plum(paint,(q-vec2(-0.058,-0.035))/0.023,aa/0.023,0.45);
	paint = plum(paint,(q-vec2(0.048,0.039))/0.031,aa/0.031,1.12);
	return plum(paint,(q-vec2(-0.009,0.009))/0.049,aa/0.049,0.23);
}

void fragment() {
	float material = floor(UV.x+0.5);
	vec3 n = normalize(n_world);
	vec3 v = normalize(CAMERA_POSITION_WORLD - room);
	vec3 r = reflect(-v,n);
	vec3 key = normalize(vec3(0.8,0.65,-0.4));
	float y = surface.y;
	float aa = clamp(fwidth(y)*0.66,0.00023,0.005);
	float rim = pow(1.0 - abs(dot(v,n)),3.0);
	float specular = pow(max(dot(r,key),0.0),51.0);
	vec3 gold = vec3(0.91,0.64,0.272);
	vec3 pearl = vec3(1.0,0.97,0.84);
	vec3 color = vec3(0.707,0.073,0.032);
	float glint = 0.138;
	float ao = 1.0;
	if (material == 0.0) {
		vec2 decal = vec2(atan(surface.x,surface.z+0.0001)*0.177, y-0.119);
		if (abs(decal.x) < 0.168) color = transfer(decal, aa, color);
		float gild = stroke(y-0.04,0.0016,aa) + stroke(y-0.203,0.0018,aa);
		color = mix(color,gold,gild);
		ao = 0.41 + 0.59*smoothstep(0.005,0.076,y);
	} else if (material == 1.0 || material == 6.0) {
		color = material == 1.0 ? gold : vec3(0.75,0.44,0.17);
		glint = 0.41;
	} else if (material == 2.0) {
		color = vec3(0.26,0.245,0.204);
		glint = 0.55;
	} else if (material == 3.0 || material == 5.0) {
		color = vec3(0.173,0.097,0.058);
		color += 0.043 * sin(surface.x*65.0 + y*472.0 + sin(surface.z*163.0));
		glint = 0.13;
	} else if (material == 4.0) {
		color = vec3(0.055,0.029,0.022);
		glint = 0.009;
	} else if (material == 7.0 || material == 8.0) {
		vec3 an = abs(n);
		vec2 board = (an.y > 0.7 ? plank.zx : (an.z > 0.7 ? plank.yx : plank.yz)) / 1.5 + vec2(0.55,0.38);
		vec3 grain = texture(wood,board).rgb;
		vec2 tilt = 2.0 * texture(bump,board).gr - 1.0;
		vec3 offset = an.y > 0.7 ? vec3(tilt.x,0.0,tilt.y) :
				(an.z > 0.7 ? vec3(tilt,0.0) : vec3(0.,tilt.y,tilt.x));
		n = normalize(n + 1.74*offset);
		NORMAL = normalize(mat3(VIEW_MATRIX) * n);
		color = vec3(0.192,0.105,0.06) + grain * vec3(1.10,1.54,1.62);
		color *= material == 8.0 ? 0.81 : 1.0;
		glint = 0.018;
		float contact = length(surface.xz);
		ao = 0.095 + 0.58*smoothstep(0.124,0.165,contact) + 0.325*smoothstep(0.136,0.254,contact);
	} else {
		ao = smoothstep(0.0,0.03,length(surface.xz)-0.014);
	}
	float filter_width = length(fwidth(r));
	float reflection = (1.0 - smoothstep(0.008,0.043,filter_width)) * (material == 0.0 ? 0.78 : 0.0);
	vec3 room_light = mix(vec3(0.24,0.148,0.108),vec3(0.52,0.625,0.749),smoothstep(-0.17,0.35,r.y));
	float wall_stripe = 1.0 - smoothstep(0.072,0.14,abs(r.x+0.17));
	room_light += vec3(0.375,0.31,0.249) * wall_stripe;
	room_light = mix(room_light, reflected_arches(r,room), reflection);
	float silver = smoothstep(0.52,0.98,dot(r,normalize(vec3(0.84,0.46,-0.42))));
	room_light += vec3(0.42,0.29,0.14)*silver;
	vec3 highlight = pearl * (0.21+glint) * specular;
	highlight += vec3(0.55,0.49,0.38) * glint * pow(max(0.0,dot(r,normalize(vec3(-0.62,0.69,0.94)))),17.0);
	highlight += (room_light*room_light + 0.54*rim*gold) * glint;
	highlight += pearl * glint * 0.46 * pow(max(0.0,dot(r,normalize(vec3(-0.17,0.56,0.81)))),81.0);
	ALBEDO = color*ao;
	EMISSION = (highlight + color*vec3(0.17,0.102,0.068))*ao;
}

void light() {
	DIFFUSE_LIGHT += (0.491 / PI)*max(dot(NORMAL,LIGHT),0.0)*ATTENUATION*LIGHT_COLOR*ALBEDO;
}
