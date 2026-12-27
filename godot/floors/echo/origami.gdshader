shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float beat;
uniform float stroke = -1.;
varying vec3 paper;
varying float light;
varying vec2 page;

void vertex() {
	// Two hinges on each wing. Keep the middle fold joined as the tip lifts.
	float angle = .43+.62*sin(beat*6.283185+INSTANCE_CUSTOM.x);
	if (stroke>=0.) angle = .79-.99*stroke+.11*sin(INSTANCE_CUSTOM.x);
	float z = abs(VERTEX.z);
	float v = max(0.,z-.29);
	float u = max(.0,z-.048-v);
	float tip = angle-.38+.18*cos(beat*6.283185+INSTANCE_CUSTOM.x);
	page = VERTEX.xz;
	VERTEX.y += sin(angle)*u+sin(tip)*v;
	VERTEX.z += sign(VERTEX.z)*((cos(angle)-1.)*u+(cos(tip)-1.)*v);
	paper = INSTANCE_CUSTOM.yzw;
	light = UV.x + .1*sin(angle)*sign(VERTEX.z);
}

void fragment() {
	float line = smoothstep(.79,.994,cos(page.x*117.));
	float margin = 1.-smoothstep(.006,.018,abs(abs(page.y)-.32));
	vec3 colour = mix(paper,vec3(1.,.975,.88),clamp(light,0.,1.));
	colour *= .62+.485*light - .075*line - .26*margin;
	ALBEDO = OUTPUT_IS_SRGB ? colour : pow(colour,vec3(2.2));
}
