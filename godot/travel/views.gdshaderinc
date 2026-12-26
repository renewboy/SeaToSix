#include "res://ui/margins.gdshaderinc"
#include "res://world/grade.gdshaderinc"
uniform float progress;
uniform float dissolve_in = 1.;
uniform vec2 frame_size = vec2(1600.,900.);
uniform bool from_alley;
uniform bool to_alley;
uniform sampler2D outgoing : source_color, filter_linear, repeat_disable;
uniform sampler2D incoming : source_color, filter_linear, repeat_disable;
uniform sampler2D linen : source_color, filter_linear, repeat_disable;
uniform vec4 linen_motion = vec4(0.,0.,1.,1.);
const vec2 STAGE_EXTENT = vec2(1600.,900.);

vec2 stage_uv(vec2 uv) {
	return .5+(uv-.5)*frame_size/STAGE_EXTENT;
}
vec2 frame_uv(vec2 p) {
	return .5+(p-.5)*STAGE_EXTENT/frame_size;
}

vec3 alley(vec2 p) {
	vec2 q=frame_uv(p);
	return evening(from_alley ? texture(outgoing,q).rgb : texture(incoming,q).rgb);
}
vec3 linen_over(vec3 base, vec2 p) {
	vec2 q=frame_uv(.5+(p-.5-linen_motion.xy/STAGE_EXTENT)/max(.001,linen_motion.z));
	if (any(lessThan(q,vec2(0.))) || any(greaterThan(q,vec2(1.)))) return base;
	vec4 print_tex=texture(linen,q);
	return mix(base,print_tex.rgb,print_tex.a*linen_motion.w);
}
vec3 departing(vec2 p) {
	if (from_alley) return linen_over(alley(p),p);
	if (any(lessThan(p,vec2(0.))) || any(greaterThan(p,vec2(1.)))) return tide_margin(frame_uv(p));
	return evening(texture(outgoing,p).rgb);
}
vec3 arriving(vec2 p) {
	if (to_alley) return linen_over(alley(p),p);
	if (any(lessThan(p,vec2(0.))) || any(greaterThan(p,vec2(1.)))) return tide_margin(frame_uv(p));
	return evening(texture(incoming,p).rgb);
}
