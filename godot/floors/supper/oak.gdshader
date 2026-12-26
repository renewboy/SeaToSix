shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fibres : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 at=p.zx*vec2(.91,.68)+.37;
	vec3 pigment=texture(wood,at).rgb;
	float vein=texture(wood,at*.52+vec2(.36,.1)).r;
	vec3 color=vec3(.244,.164,.098)+pigment*vec3(1.25,1.35,1.2)+vein*.135;
	float bowl = length((p.xz-vec2(-.158,.042))/vec2(.097,.096));
	float pan = length((p.xz-vec2(.211,-.089))/vec2(.129,.118));
	float dish = length((p.xz-vec2(.313,.153))/vec2(.081,.074));
	float ao=smoothstep(.53,1.49,min(dish,min(bowl,pan)));
	float lamina=smoothstep(.0,.0018,abs(fract((p.z+.48)/.15)-.5)*.15);
	vec2 grain=texture(fibres,at).gr-.5;
	NORMAL=normalize(NORMAL+vec3(grain*.76,0.));
	ALBEDO=color*(.49+.51*ao)*(.97+.03*lamina);
	ROUGHNESS=.46+vein*.23;
	SPECULAR=.27;
	EMISSION=color*vec3(.19,.092,.025)*ao;
}
