shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float moment;
uniform float reveal;

void vertex(){
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}
void fragment(){
	vec2 q=(UV-.5)*2.;
	float a=moment*.84+.22*sin(moment*2.8);
	mat2 spin=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	float d=length(q);
	vec2 p=abs(spin*q);
	float rays=exp(-85.*min(p.x,p.y))*(1.-smoothstep(.19,.65,d));
	float core=1.-smoothstep(.051,.163,d);
	float glow=exp(-d*5.3);
	float flick=.89+.09*sin(moment*3.1)+.04*sin(moment*7.5);
	ALBEDO=vec3(1.,.53,.104)*glow + vec3(1.,.89,.542)*(rays+.59*core);
	ALPHA=reveal*(1.-smoothstep(.69,.98,d))*flick;
}
