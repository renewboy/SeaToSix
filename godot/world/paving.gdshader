shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D fines : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rough_normal : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 face;

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = NORMAL;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.173,.127,.151));
	v += dot(v,v.yzx+28.37);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec3 stone = COLOR.rgb;
	if (abs(face.y)>0.9 && pos.y<0.16) {
		bool walk = abs(pos.x+0.54)>2.10;
		vec2 p = pos.xz * (walk ? vec2(1.61,2.42) : vec2(2.3,4.2));
		vec2 pixel = max(fwidth(p),vec2(0.001));
		p.x += 0.5*mod(floor(p.y),2.0);
		vec2 joint = .5 - abs(fract(p)-.5);
		vec2 line = 1.-smoothstep(vec2(.003),min(vec2(.48),.030+pixel*.77),joint);
		float detail = 1.-smoothstep(.18,.89,max(pixel.x,pixel.y));
		float chip = hash(floor(p));
		float grit = texture(fines,pos.xz * .81).r-.46;
		vec2 micro = texture(rough_normal,pos.xz*.81).xy-.46;
		float bevel = exp(-min(joint.x,joint.y)*48.);
		stone += vec3(.18,.155,.14)*grit;
		vec3 normal = normalize(vec3(1.38*micro.x,1.,1.38*micro.y));
		vec2 edge = (fract(p)-.5)*line;
		normal.xz += edge*.38;
		NORMAL = normalize((VIEW_MATRIX*vec4(normal,0.)).xyz);
		stone *= 1.-.12*bevel;
		float dirt = 0.66+0.34*smoothstep(0.,1.1,abs(abs(pos.x+0.54)-2.1));
		stone *= (0.92+0.23*chip+detail*(0.08*grit -0.29*max(line.x,line.y)))*dirt;
		vec2 patch = vec2(0.14*pos.z-0.28*pos.x,pos.z*0.45+pos.x*0.54);
		stone *= 0.89+0.09*sin(patch.x)+0.04*sin(patch.y);
	}
	ALBEDO = stone;
	EMISSION = stone*vec3(0.057,0.068,0.09);
}
