shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D distance_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 centre;
uniform vec3 portrait;
uniform vec3 far_left;
uniform vec3 far_right;
uniform float clock;
uniform float high;

void vertex() {
	POSITION=vec4(VERTEX.xy,1.,1.);
}

// The waterline rises through the room. Only the immersed surfaces
// inherit the light shafts from the window and the deep blue of the water.
void fragment(){
	float z=textureLod(distance_map,SCREEN_UV,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=2.*z-1.;
	#endif
	vec4 eye=INV_PROJECTION_MATRIX*vec4(2.*SCREEN_UV-1.,z,1.);
	vec3 p=(INV_VIEW_MATRIX*vec4(eye.xyz/eye.w,1.)).xyz-centre;
	float depth=1.-smoothstep(1.42,2.52,p.z);
	float line=high*2.65+.054*sin(7.9*p.x-3.*clock)+.022*sin(17.*p.z+2.*clock);
	float wet=1.-smoothstep(line-.16,line+.08,p.y);
	float gaze=smoothstep(.17,.672,length(p-portrait));
	float window=mix(.74,1.,smoothstep(-2.,.0,p.z));
	float hand=smoothstep(.047,.41,min(distance(p,far_left),distance(p,far_right)));
	float density=wet*depth*window*high*gaze*(.17+.83*hand);
	vec3 blue=mix(vec3(.017,.153,.232),vec3(.058,.333,.371),smoothstep(.8,2.11,p.y));
	vec2 q=vec2(p.x+.81*p.y,p.z-.41*p.y);
	float rays=sin(7.*q.x+.72*cos(3.*q.y+clock))+.59*cos(13.*q.x-.52*clock)+.27*sin(29.*q.x+.41*clock);
	float shaft=smoothstep(.23,1.87,rays)*smoothstep(.67,2.23,p.y);
	float shine=exp(-32.*abs(line-p.y));
	ALBEDO=blue+vec3(.587,.435,.18)*shaft+vec3(.71,.83,.68)*shine;
	ALPHA=density*(.72-.23*shaft);
}
