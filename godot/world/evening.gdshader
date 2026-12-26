shader_type canvas_item;
render_mode unshaded;

// The perspective pass is sampled one-to-one. Keep the colour transform local:
// no edge displacement or borrowing the colour of an adjacent garment.
void fragment() {
	vec3 src = texture(TEXTURE, UV).rgb;
	float y = dot(src, vec3(0.242,0.677,0.081));
	vec3 color = (src-0.29)*1.055 + 0.29;
	color += vec3(0.002,0.012,0.03)*(1.0-smoothstep(0.12,0.55,y));
	float warmth = smoothstep(.09,.41,src.r-src.b+.08);
	color += vec3(.028,.012,.002)*warmth*smoothstep(0.3,.77,y);
	float shoulder = smoothstep(0.68,1.,y);
	color = mix(color,src,0.71*shoulder);
	COLOR = vec4(mix(vec3(y),color,0.98),1.0);
}
