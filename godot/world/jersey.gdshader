shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec2 air;
varying vec3 loc;
varying float cloth;

void vertex(){
	cloth = UV2.y;
	float wind = sin(1.73*air.x+2.8*VERTEX.x+3.4*UV.y);
	float hang = UV2.x;
	VERTEX.x += hang * (-.24+0.15*wind - air.y*0.19);
	VERTEX.z += hang * (0.065*sin(UV.x*26.+wind*3.+UV.y*6.)+0.16*wind);
	VERTEX.y += hang * (0.04*cos(11.4*UV.x+wind*2.)+0.08*air.y);
	loc = VERTEX;
}

void fragment(){
	vec3 n = normalize(cross(dFdx(loc),dFdy(loc)));
	float sun = abs(dot(n,vec3(.28,.2,.91)));
	float folds = sin(34.*UV.x+sin(2.25*air.x+5.7*UV.y));
	float seam = 1.-smoothstep(0.003,0.012,abs(UV.y-0.025));
	vec3 albedo = COLOR.rgb * mix(vec3(0.54,0.54,0.63),vec3(1.15,1.065,1.0),sun);
	albedo += vec3(0.092,0.05,0.023) + cloth*(0.043*folds+0.073*seam);
	ALBEDO = albedo;
}
