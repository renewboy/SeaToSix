shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D distance_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 floor_origin;
uniform float clock;
uniform float swell;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

// Reconstruct the actual walls, cupboard, ceiling and moving figure. Light
// is fixed in room space even as the camera passes under the sheet.
void fragment() {
	float z = textureLod(distance_map, SCREEN_UV, 0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2. - 1.;
	#endif
	vec4 eye = INV_PROJECTION_MATRIX * vec4(2.*SCREEN_UV-1.,z,1.);
	vec3 p = (INV_VIEW_MATRIX * vec4(eye.xyz/eye.w,1.)).xyz-floor_origin;
	float weight = smoothstep(-.13,.04,p.z)*(1.-smoothstep(3.4,4.5,p.z));
	vec2 q = vec2(p.x+.37*p.y-.43*p.z,p.y+.76*p.z+.22*p.x)*7.6;
	float t = clock*1.19;
	vec2 curl = q + 1.2*sin(q.yx*1.09+vec2(-t,t*.62))+.46*cos(q*.83-t);
	vec2 crests = sin(curl+vec2(.49*t,-t))+.34*cos(curl.yx*2.17+1.25*t);
	float cap = abs(crests.x+crests.y*.8-.11);
	float glint = pow(max(0.,1.-.63*cap),8.)+.42*pow(max(0.,1.-abs(crests.y)),10.);
	weight *= mix(.21,1.,smoothstep(.74,1.43,length(p-vec3(.22,1.33,1.88))));
	weight *= .2+.8*smoothstep(.18,.52,length(p-vec3(.25,1.58,.94)));
	ALBEDO = vec3(.029,.13,.17)+glint*vec3(.34,.54,.49);
	ALPHA = weight*swell;
}
