shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform float beat;
uniform vec2 stroke;
uniform float swell;
uniform vec3 tint;
varying float line_id;

void vertex() {
	line_id = UV2.x;
	float a = UV.x*33.+line_id*.8;
	float raise = sin(a-beat*1.57);
	VERTEX.y += (.086+.038*line_id)*raise;
	VERTEX.x += (.064+.025*line_id)*cos(a-beat*1.57);
}

void fragment() {
	float u = UV.x;
	float y = UV.y-.5;
	float head = stroke.x-.018*line_id;
	float distance_to_head = abs(u-head);
	float impact = exp(-distance_to_head*26.)*(.48+.92*stroke.y);
	float a = u*44.+line_id*1.6-beat*1.57;
	float flow = pow(max(.0,cos(a)),4.);
	float dist = length(vec2(sin(a)*.97,y));
	float glint = .44*exp(-dist*12.)+impact*(exp(-abs(y)*5.)+.85*exp(-abs(y)*16.));
	float thread = .48*exp(-abs(y)*66.)+.16*exp(-abs(y)*11.);
	float breath = .56+.44*cos(14.*u-beat*1.57+line_id*.54);
	float edge = smoothstep(.0,.12,u)*(1.-smoothstep(.91,1.,u));
	ALBEDO = mix(COLOR.rgb,tint,.49*breath)+vec3(.5)*glint;
	ALPHA = edge*swell*(glint+thread*(.52+.62*breath+flow+impact));
}
