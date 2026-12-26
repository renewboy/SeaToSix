shader_type canvas_item;
render_mode unshaded;
// Letterpress margins for close-up tabletop scenes outside the designed crop.
void fragment(){
	vec2 p = UV*2.-1.;
	float t = TIME*.41;
	float y = p.y+.042*cos(p.x*5.2-t)+.018*sin(p.x*3.9+t);
	float fine = abs(fract(y*9.)-.5);
	float stroke = 1.-smoothstep(.004,.024,fine);
	vec3 ink = mix(vec3(.061,.177,.214),vec3(.142,.30,.323),.46+.37*sin(y*8.5-p.x*1.28));
	COLOR = vec4(ink+stroke*.039,1.);
}
