shader_type canvas_item;
render_mode unshaded;
uniform float expanded;
uniform vec2 margin;
void fragment(){
	vec2 p=UV*(1.+2.*margin)-margin;
	float corner = (1.-smoothstep(.0,.24,p.y))*(1.-smoothstep(.17,.51,p.x));
	float wide = mix(.97,.18,smoothstep(.14,.65,p.x));
	COLOR = vec4(.034,.126,.173,mix(.67*corner,wide,expanded));
}
