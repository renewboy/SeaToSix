shader_type spatial;
render_mode cull_disabled;
uniform sampler2D crayon : source_color,filter_linear;
uniform sampler2D lime : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float exposed;
uniform bool face_sheet;
varying vec3 pos;
varying float curl;

vec3 surface(vec2 uv) {
	float edge = exposed+.012*sin(8.*uv.x+3.*exposed)+.015*cos(4.*uv.x)-.032*uv.x;
	float a = max(0.,edge-uv.y);
	float t = a/(.05+.052*a);
	float r = .096+.019*a;
	return vec3((uv.x-.5)*2.24,1.12-2.24*max(uv.y,edge)+sin(t)*r,
		.013+r*(1.-cos(t))+.043*a);
}
void vertex(){
	curl = 0.;
	if(face_sheet){
		VERTEX = surface(UV);
		NORMAL = normalize(cross(surface(UV+vec2(0.,.0003))-VERTEX,surface(UV+vec2(.0003,0.))-VERTEX));
		curl = VERTEX.z;
	}
	pos = VERTEX;
}
void fragment(){
	vec3 chalk = texture(lime,UV*1.83).rgb;
	if (face_sheet){
		vec2 q = fract(UV*vec2(13.,13.))-.5;
		float t = abs(atan(q.y,q.x+.0001));
		float a = length(q);
		float petal = (1.-smoothstep(.104,.155,a-.082*cos(t*5.)));
		float lattice = 1.-smoothstep(.002,.019,abs(abs(q.x)+abs(q.y)-.50));
		vec3 paper = mix(vec3(.38,.588,.562),vec3(.672,.747,.602),petal*.89+lattice*.41);
		paper = mix(paper,vec3(.863,.755,.536),smoothstep(.058,.145,curl));
		float trim = smoothstep(.473,.478,abs(UV.x-.5));
		ALBEDO = mix(paper,paper*vec3(1.27,1.09,.91),trim)*(.68+.68*chalk.r);
	} else {
		vec3 color = texture(crayon,UV).rgb;
		ALBEDO = color*(.48+chalk.r) * (1.-.28*exp(-abs(UV.y-exposed+.058)*39.));
		EMISSION = color*vec3(.139,.094,.04);
	}
	ROUGHNESS = .84;
}
