shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform float clock;
uniform float glow;
varying float sun;
void vertex(){
	float phase=clock*.67 + VERTEX.x*2.6 + VERTEX.z*2.13;
	VERTEX.x += .16*sin(phase);
	VERTEX.y += .155*cos(phase*1.16);
	sun = (.25+.75*glow)*smoothstep(.0,1.,sin(phase*2.));
}
void fragment(){
	ALBEDO=vec3(1.,.81,.48);
	ALPHA=sun*.74*(1.-smoothstep(.05,.49,length(UV-.5)));
}
