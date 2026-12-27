float daylight_mask(sampler2D pane, vec2 pos, float t) {
	vec2 coord = (pos-.5)*.94+.5;
	vec2 breeze = vec2(sin(.42*t+pos.y*4.),cos(.57*t+pos.x*2.));
	coord += breeze*.008+vec2(.003*sin(.75*t+18.*pos.y),.0);
	return texture(pane,coord).r;
}
