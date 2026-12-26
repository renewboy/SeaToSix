shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform sampler2D weave : source_color, repeat_enable,filter_linear_mipmap_anisotropic;
uniform float drop;
uniform float hand;
uniform float gather = 0.;
vec3 shape(vec2 uv){
	float t = TIME*1.38;
	float v = uv.y;
	float a = uv.x*TAU*7. + v*.83*sin(5.*v-t);
	float wind = (.5+.44*sin(t-2.6*v+uv.x))*v*v;
	float fold = gather*smoothstep(.02,.65,v);
	float span = mix(.52+.19*v,.132+.15*max(0.,v-.67),fold);
	wind *= 1.-.88*fold;
	return vec3(-hand*(uv.x*span+.076*sin(5.*v-t)*v*(1.-.85*fold)+.28*wind),
		-drop*v+.18*wind+v*.043*cos(a),.046*sin(a)+wind*.35+.09*v);
}
void vertex(){VERTEX = shape(UV);}
void fragment(){
	vec3 cotton = texture(weave,UV*vec2(.85,2.94)).rgb;
	float groove = .5+.5*sin(UV.x*TAU*7.+UV.y*.83*sin(5.*UV.y-TIME*1.38));
	float edge = step(.966,UV.y)+step(.94,UV.x)+step(UV.y,.025);
	float lace = (1.-smoothstep(.003,.007,abs(.896+.014*sin(UV.x*68.)-UV.y)));
	ALBEDO = vec3(1.,.885,.717)*(.84+.15*groove+.24*(cotton.r-.52));
	ALPHA = clamp(.42+.36*groove+.25*edge+.31*lace,.15,.93);
}
