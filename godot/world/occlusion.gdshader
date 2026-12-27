shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D view_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D distance_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float influence : hint_range(0,2) = 1.0;
uniform float mist : hint_range(0,1) = 1.0;
// Position and strength of the character's local skin scattering.
uniform vec4 skin_scatter = vec4(0.);
// Small mounted reliefs have their own soft contact on the backing.
uniform vec3 relief_center;
uniform vec3 relief_extent;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Project rays back to metres. In Compatibility, sampled depth is [0,1]
// while clip depth is [-1,1]. No neighbouring colour is used at any point.
vec3 sample_view(vec2 uv, vec4 inv) {
	float z = textureLod(distance_map, uv, 0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z*2.0 - 1.0;
	#endif
	float depth = 1.0 / (z * inv.z + inv.w);
	return vec3((uv*2.0-1.0)*inv.xy,-1.0)*depth;
}

vec3 tangent_at(vec2 uv,vec2 step_uv,vec3 p,vec4 inv) {
	vec3 e = sample_view(uv+step_uv,inv)-p;
	vec3 w = p-sample_view(uv-step_uv,inv);
	return dot(e,e)<dot(w,w)?e:w;
}

float contribution(vec3 d,vec3 n,float bias,float extent) {
	float len = max(length(d),0.0001);
	float angle = max(dot(n,d)/len - bias, 0.);
	return angle * (1. - smoothstep(0.02,extent,len));
}

void fragment() {
	vec2 at = SCREEN_UV;
	vec2 pixel = 1./VIEWPORT_SIZE;
	vec4 inv = vec4(INV_PROJECTION_MATRIX[0].x, INV_PROJECTION_MATRIX[1].y,
	                INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w);
	vec3 p = sample_view(at,inv);
	vec3 src = textureLod(view_color,at,0.).rgb;
	vec3 color = src;
	if (-p.z < 75.0) {
		vec3 tx = tangent_at(at,vec2(pixel.x,0.),p,inv);
		vec3 ty = tangent_at(at,vec2(0.,pixel.y),p,inv);
		vec3 n = normalize(cross(tx,ty));
		if (dot(n,p)>0.) n = -n;
		float metre = VIEWPORT_SIZE.y*0.5/(abs(inv.y)*max(0.2,-p.z));
		float ao = 0.;
		// Rotating the sample directions between rings catches both shelf lips
		// and narrow openings without temporal noise on a moving camera.
		vec2 spoke = vec2(0.99875,0.04998);
		for(int i=0;i<18;i++) {
			float rr = i < 6 ? 0.022 : (i < 12 ? 0.098 : 0.285);
			float r = clamp(metre*rr, 1.5, i<6 ? 5. : (i<12 ? 14. : 36.));
			vec2 off = floor(spoke*r+0.5)*pixel;
			vec3 diff = sample_view(at+off,inv)-p;
			ao += contribution(diff,n,0.097,0.12+1.47*rr);
			spoke = mat2(vec2(-0.737369,0.67549),vec2(-0.67549,-0.737369))*spoke;
		}
		vec3 world = (INV_VIEW_MATRIX * vec4(p,1.)).xyz;
		float shade = influence;
		if (relief_extent.x>0.) {
			vec3 q = abs(world-relief_center)/relief_extent;
			shade *= smoothstep(.94,1.04,max(max(q.x,q.y),q.z));
		}
		if (skin_scatter.w > 0.) {
			vec3 offset = world-skin_scatter.xyz;
			float skin = 1.-smoothstep(.010,.026,dot(offset,offset));
			shade *= 1.-skin*skin_scatter.w;
		}
		ao = min(0.56,ao*shade*0.118);
		color *= 1. - vec3(1.02,0.94,0.83)*ao;
		float far_wall = smoothstep(5.,60.,-p.z);
		float height = world.y;
		vec3 horizon = mix(vec3(.67,.727,.813),vec3(1.,.781,.564),smoothstep(1.,19.,height));
		float fade = mist * (0.043*smoothstep(1.5,13.,-p.z) + 0.268*far_wall);
		color = mix(color, horizon, fade);
		// Forward-scattered light in the warm humid air. A foreground
		// wall never receives the same haze as the opening of the lane.
		vec3 v = normalize(mat3(INV_VIEW_MATRIX)*p);
		float angle = length(v-normalize(vec3(.051,.126,-1.)));
		float strength = .105*exp(-5.2*angle)*smoothstep(3.,34.,-p.z);
		color += vec3(1.,.73,.32)*strength;
	}
	ALBEDO = color;
}
