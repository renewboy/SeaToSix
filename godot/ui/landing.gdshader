shader_type canvas_item;
render_mode unshaded;
uniform float expanded;
uniform vec2 margin;
uniform sampler2D tide : source_color,filter_linear_mipmap,repeat_disable;

void fragment() {
	vec2 p = UV*(1.+2.*margin)-margin;
	if (expanded < .5) {
		float corner = (1.-smoothstep(.0,.24,p.y))*(1.-smoothstep(.17,.51,p.x));
		COLOR = vec4(.034,.126,.173,.67*corner*COLOR.a);
	} else {
		// Keep the wave hems near the corners, clear of the floor names.
		float edge = min(UV.x,1.-UV.x);
		float hem = 1.-smoothstep(.09,.47,edge);
		vec2 corner = vec2(step(.5,UV.x),1.);
		vec2 q = UV+(UV-corner)*vec2(.51*hem,.55);
		vec3 sea = mix(texture(tide,UV).rgb,texture(tide,q).rgb,smoothstep(.43,.65,UV.y));
		float rim = dot(UV-.5,UV-.5);
		sea *= 1.12-.56*rim;
		sea *= 1.-.20*(1.-smoothstep(.00,.17,p.y));
		COLOR = vec4(sea,COLOR.a);
	}
}
