shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_normal : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
void vertex() {
	pos = VERTEX;
}
void fragment() {
	float wood = smoothstep(.29,.58,COLOR.r);
	vec2 uv = vec2((pos.x+pos.z)*1.86,pos.y*.49);
	vec3 plank = texture(oak,uv).rgb;
	vec2 groove = texture(wood_normal,uv).xy-.5;
	float stain = clamp(plank.r-0.191,-.085,.083);
	vec3 tint = COLOR.rgb * (1.+wood*stain*1.89);
	ALBEDO = tint;
	NORMAL = normalize(NORMAL+vec3(groove*wood*.26,0.));
	ROUGHNESS = mix(.33,.73+stain,wood);
	METALLIC = 0.46*(1.-wood);
	EMISSION = tint * vec3(.084,.057,.035);
}
