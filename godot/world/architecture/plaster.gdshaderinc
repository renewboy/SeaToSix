// Texture coordinates are metres in world space. Each normal map is
// reconstructed in its own projection before combining the three slopes.
uniform sampler2D plaster_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_bump : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_rough : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 limewash(vec3 p, vec3 w, inout vec3 n, out float rough) {
	vec3 color = texture(plaster_color,p.zy).rgb * w.x +
			texture(plaster_color,p.xz).rgb * w.y + texture(plaster_color,p.xy).rgb * w.z;
	vec2 dx = texture(plaster_bump,p.zy).xy - 0.46;
	vec2 dy = texture(plaster_bump,p.xz).xy - 0.46;
	vec2 dz = texture(plaster_bump,p.xy).xy - 0.46;
	vec3 gradient = vec3(0.0,dx.y,dx.x)*w.x + vec3(dy.x,0.0,dy.y)*w.y + vec3(dz,0.0)*w.z;
	n = normalize(n + 2.65 * (gradient - n * dot(gradient,n)));
	rough = dot(w, vec3(texture(plaster_rough,p.zy).r, texture(plaster_rough,p.xz).r, texture(plaster_rough,p.xy).r));
	return clamp((color - vec3(0.488,0.444,0.342)) * 1.62, -0.27, 0.21);
}
