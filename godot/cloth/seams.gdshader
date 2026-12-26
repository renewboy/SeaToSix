shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://cloth/diffusion.gdshaderinc"

// The actual fabric occludes this pass. Only the air between adjacent
// selvages can catch light, within their shared vertical span.
uniform vec4 first_gap;
uniform vec4 second_gap;
uniform float overlap;
uniform float connected;
uniform vec2 scarf;

float aperture(vec2 p, vec4 span) {
	vec2 d = min(p-span.xy,span.zw-p);
	return smoothstep(0.,22.,d.x)*smoothstep(0.,54.,d.y);
}

void fragment() {
	vec2 stage = whale_bounds.xy+UV*whale_bounds.zw;
	float left = aperture(stage,first_gap);
	float right = aperture(stage,second_gap)*overlap;
	float reach = min(stage.y-scarf.x,scarf.y-stage.y);
	right *= mix(1.,smoothstep(-128.,-5.,reach),connected);
	float amount = max(left,right);
	vec4 haze = vec4(0.);
	if (amount>.001) {
		haze = diffuse_whale(UV,17.);
		// Skylight scatters through the gap. Keep the outline translucent
		// even when the walls behind it are in deep shadow.
		haze.rgb = haze.rgb*.80+vec3(.146,.177,.179)*haze.a;
		haze *= amount*presence*.82;
	}
	COLOR = haze;
}
