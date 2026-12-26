shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never;
uniform float clock;
uniform float heat;
varying vec3 n;
varying float alpha;

void vertex(){
	float t = fract(clock*(.36+.063*UV2.y)+UV2.x);
	float radius = (.7+heat*.59)*sin(PI*t);
	VERTEX *= radius;
	VERTEX += COLOR.rgb*vec3(2.,0.,2.)-vec3(1.,0.,1.);
	VERTEX.y += (.51+2.36*heat+COLOR.a)*t;
	VERTEX.xz += t*vec2(.34*sin(clock+UV2.x*13.),.19);
	alpha = smoothstep(.02,.25,t)*(1.-smoothstep(.71,1.,t));
	n = normalize(mat3(MODELVIEW_MATRIX)*NORMAL);
}
void fragment(){
	vec3 normal = normalize(n);
	float sparkle = smoothstep(.90,.976,dot(normal,normalize(vec3(-.54,.72,.62))));
	float edge = pow(1.-abs(dot(normal,VIEW)),1.42);
	ALBEDO = mix(vec3(.99,.53,.169),vec3(1.,.99,.812),sparkle+edge);
	ALPHA = min(1.,.21+.99*edge+sparkle)*alpha;
}
