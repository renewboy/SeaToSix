shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float progress;
uniform float clock;
uniform sampler2D stair : source_color,filter_linear,repeat_disable;
uniform sampler2D ripples : repeat_enable,filter_linear_mipmap;

void vertex() {
	// Follow the motion of the enamel basin's surface.
	float tide=.54*sin(14.8*UV.y+7.*UV.x-clock*3.1)+.33*sin(21.*UV.x-1.2*clock+5.5*UV.y);
	VERTEX.y+=.00034*tide*(1.-smoothstep(.72,1.,length(UV)))+.00003;
}

void fragment() {
	vec2 drift=clock*vec2(-.013,.035);
	vec4 swell=texture(ripples,UV*vec2(.394,.43)+drift)-.5;
	vec4 chop=texture(ripples,UV*vec2(.86,1.36)-drift*.77+.065*swell.rg)-.5;
	vec2 tilt=swell.rg+.49*chop.rg;
	float d=length(UV-vec2(.403,.107))+.038*tilt.x;
	float front=smoothstep(.24,.56,progress)*1.63-.04;
	float surface=1.-smoothstep(.91,.983,length(UV));
	float depth=1.-smoothstep(-.16,.16,d-front);
	float veil=1.-smoothstep(.404,.637,progress);
	vec3 well=texture(stair,SCREEN_UV+tilt*vec2(.02,.038)*veil).rgb;
	well+=vec3(.096,.194,.207)*veil*(.69+swell.b);
	float rim=exp(-abs(front-d)*49.)*(.49+chop.b);
	ALBEDO=well+vec3(.74,.92,.98)*rim*.46;
	ALPHA=surface*depth*smoothstep(.24,.513,progress);
}
