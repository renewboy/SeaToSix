shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords, fog_disabled;
uniform float paper_z;

void vertex() {
	// The carving can rise or roll during the hand-off from the drawing.
	// The shadow stays just above the paper regardless of the fish's size.
	VERTEX.z = paper_z+.0004;
}

void fragment() {
	// Soft lobes for the belly, tail stock and the two forks of the tail.
	vec2 p = (UV-.5)*vec2(-126.,57.)+vec2(50.,0.);
	float body = length((p-vec2(31.,0.))*vec2(.031,.086));
	float stock = length((p-vec2(62.,0.))*vec2(.047,.16));
	vec2 fin = vec2(p.x-86.,abs(p.y)-6.);
	float fork = length(vec2(.86*fin.x+.51*fin.y,.86*fin.y-.51*fin.x)*vec2(.061,.195));
	float contact = 1.-smoothstep(.56,1.36,body);
	contact = max(contact,.67*(1.-smoothstep(.36,1.65,min(stock,fork))));
	ALBEDO = vec3(.085,.18,.19);
	ALPHA = .28*contact;
}
