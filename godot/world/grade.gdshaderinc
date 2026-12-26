vec3 evening(vec3 src) {
	float y = dot(src, vec3(0.242,0.677,0.081));
	vec3 color = (src-0.29)*1.055 + 0.29;
	color += vec3(0.002,0.012,0.03)*(1.0-smoothstep(0.12,0.55,y));
	float warmth = smoothstep(.09,.41,src.r-src.b+.08);
	color += vec3(.028,.012,.002)*warmth*smoothstep(0.3,.77,y);
	float shoulder = smoothstep(0.68,1.,y);
	color = mix(color,src,0.71*shoulder);
	return mix(vec3(y),color,0.98);
}
