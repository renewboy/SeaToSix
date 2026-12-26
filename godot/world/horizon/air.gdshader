shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float wind;
varying vec3 ray;

void vertex() {
	ray = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 d = normalize(ray);
	float h = max(0., d.y);
	float sun = smoothstep(-.6,.55,d.x);
	vec3 sky = mix(vec3(1.,.936,.793), vec3(1.,.741,.666), smoothstep(0.,.049,h));
	sky = mix(sky,vec3(.594,.718,.936),smoothstep(.038,.156,h));
	sky = mix(sky,vec3(.284,.543,.902),smoothstep(.13,.64,h));
	sky = mix(sky,vec3(.19,.429,.78),smoothstep(.62,.92,h));
	sky += vec3(.091,.052,.024) * sun * smoothstep(.07,.48,h);
	vec2 uv = d.xz / max(.081,h) + vec2(.0022, .00021)*clock;
	float warp = texture(field,uv * .128).r - .5;
	float haze = texture(field,uv * vec2(.088,.257) + warp * .068).r;
	float wisp = texture(field,uv * vec2(.275,.461) + vec2(.13,.24)*warp + clock * .00029).r;
	float dry = texture(field, d.xy * vec2(2.,3.)).r - .5;
	float cirrus = smoothstep(.54,.765, haze * .61 + .39 * wisp + dry * .088);
	vec3 milk = mix(vec3(.982,.807,.795),vec3(.928,.888,.919),smoothstep(.11,.74,h));
	sky = mix(sky, milk, cirrus * (.33 + .11*wind) * smoothstep(.025,.204,h));
	float paper = texture(field,d.xy * vec2(18.,28.)).r - .5;
	sky += (dry * .048 + warp * .046 + paper * .039) * smoothstep(.03,.15,h);
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky,vec3(2.2));
}
