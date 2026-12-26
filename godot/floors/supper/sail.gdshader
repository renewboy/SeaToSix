shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock;
uniform float raised;
varying vec3 n;
void vertex(){
	if(UV.x==1.) VERTEX.z *= 1.+.22*sin(clock*3.8+VERTEX.y);
	if(UV.x==2.) VERTEX.z += .24*sin(clock*6.7+8.*VERTEX.x);
	VERTEX.y = min(VERTEX.y,.702) + max(0.,VERTEX.y-.702)*raised;
	n=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	vec3 tint=COLOR.rgb;
	float sun=abs(dot(n,normalize(vec3(.56,.61,-.62))));
	ALBEDO=tint*(.65+.47*sun)+vec3(.071,.029,.01);
	if(UV.x>=1.) ALBEDO+=vec3(.21,.165,.10);
}
