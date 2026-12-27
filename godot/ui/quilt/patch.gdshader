shader_type canvas_item;
render_mode unshaded;

uniform sampler2D atlas : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 region;
uniform float lift;
uniform float locked;

float edge_alpha(vec2 uv, vec2 texel, float lod) {
	vec2 d = min(uv-region.xy,region.xy+region.zw-uv) / texel;
	return textureLod(atlas,uv,lod).a * smoothstep(-1.,1.,min(d.x,d.y));
}

void fragment() {
	// The padded quad gives the shadow and the soft gold binding room to
	// follow the cut edge, even at the narrow gaps between atlas regions.
	vec2 q = (UV - .5) * 1.2 + .5;
	vec2 uv = region.xy + q * region.zw;
	vec2 px = 1. / vec2(textureSize(atlas,0));
	vec2 edge = min(q, 1. - q) * region.zw / px;
	vec4 dye = texture(atlas,uv);
	float cloth = smoothstep(.09,.91,dye.a) * smoothstep(-.8,.1,min(edge.x,edge.y));
	vec2 cast = vec2(3.,6.) + vec2(5.,9.) * lift;
	float dark = .67 * edge_alpha(uv-cast*px,px,2.4);
	float rim = 0.;
	if (lift > .001) {
		vec2 x = vec2(3.8*px.x,0.);
		vec2 y = vec2(0.,3.8*px.y);
		float across = max(edge_alpha(uv+x,px,1.7),edge_alpha(uv-x,px,1.7));
		float down = max(edge_alpha(uv+y,px,1.7),edge_alpha(uv-y,px,1.7));
		rim = smoothstep(.20,.75,max(across,down)) * lift;
	}
	vec3 silk = mix(vec3(.018,.087,.135),vec3(1.,.78,.39),rim);
	float luma = dot(dye.rgb,vec3(.25,.6,.15));
	vec3 faded = mix(vec3(luma),dye.rgb,.55) * vec3(.73,.81,.86) + vec3(.025,.07,.086);
	vec3 color = mix(dye.rgb,faded,locked);
	color *= .965 + .08 * lift;
	float under = max(dark,rim);
	float coverage = cloth + under * (1.-cloth);
	COLOR = vec4(mix(silk,color,cloth/max(.001,coverage)),coverage*COLOR.a);
}
