shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock;
uniform float raised;
uniform float dusk;
uniform float ink;
varying vec3 local;
varying vec3 n;
void vertex(){
	local = VERTEX;
	if(UV.x==1.) VERTEX.z *= 1.+.22*sin(clock*3.8+VERTEX.y);
	if(UV.x==2.) VERTEX.z += .24*sin(clock*6.7+8.*VERTEX.x);
	VERTEX.y = min(VERTEX.y,.702) + max(0.,VERTEX.y-.702)*raised;
	VERTEX.z *= 1.-.97*ink;
	n=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	vec3 tint=COLOR.rgb;
	float sun=abs(dot(n,normalize(vec3(.56,.61,-.62))));
	ALBEDO=tint*(.65+.47*sun)+vec3(.071,.029,.01);
	if(UV.x>=1.) {
		vec2 weave = local.xy * vec2(123.,98.);
		float seam = abs(fract(local.y*1.8)-.5);
		float rib = smoothstep(.44,.5,seam);
		ALBEDO += vec3(.15,.09,.053)+.025*sin(weave.x)*cos(weave.y)-rib*.094;
	}
	vec3 cobalt = mix(vec3(.026,.103,.258),vec3(.084,.375,.647),COLOR.r);
	cobalt += .045*sin(local.y*84.+sin(local.x*53.));
	ALBEDO=mix(ALBEDO,cobalt,ink);
	if(dusk>.0){
		float cloth=smoothstep(.91,1.,UV.x);
		vec3 lee=mix(ALBEDO*vec3(.69,.442,.523),ALBEDO*vec3(1.,.81,.69),cloth);
		lee+=vec3(.35,.131,.04)*max(.0,sun-.34)*cloth;
		float glow=exp(-abs(local.y-.16)*7.);
		lee+=vec3(.22,.11,.085)*glow;
		ALBEDO=mix(ALBEDO,lee,dusk);
	}
}
