shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float phase;
uniform float swell;
uniform sampler2D water : repeat_enable,filter_linear_mipmap;
varying float height;
void vertex(){
	float d=length((UV-.5)*vec2(1.,.8));
	height=sin(phase*7.9+UV.x*7.2+UV.y*1.44);
	VERTEX.y+=swell*(.076+.037*height+.009*sin(11.*UV.y-phase*4.));
}
void fragment(){
	vec2 d=UV-.5;
	float side=max(abs(d.x),abs(d.y));
	vec2 bend=texture(water,UV*.55+vec2(.06,-.13)*phase).rg-.5;
	float band=sin(23.*d.x+31.*d.y+height*2.5+8.*bend.r);
	float glint=pow(.5+.5*band,9.);
	vec3 col=mix(vec3(.024,.29,.47),vec3(.06,.79,.86),.51+.29*height+bend.g);
	ALBEDO=col+vec3(.91,.95,.85)*(.64*glint+.62*smoothstep(.415,.505,side));
	ALPHA=swell*(1.-smoothstep(.44,.506,side+.019*bend.x))*.91;
}
