shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D plank : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D window_light : repeat_disable,filter_linear_mipmap;
uniform vec2 extent;
uniform float clock;
uniform vec2 hoop;
#include "res://ui/quilt/desk.gdshaderinc"
uniform sampler2D spool : repeat_disable, filter_linear_mipmap;
uniform sampler2D bloom : repeat_disable, filter_linear_mipmap;
uniform vec4 workbox;
uniform vec4 sprig;
uniform vec2 centre;
uniform vec2 sheet;
varying vec2 p;

void vertex() {
	p = (UV-.5)*extent+vec2(800.,450.);
}
float seam(vec2 q,vec2 a) {
	vec2 s = abs(q)-a;
	return length(max(s,vec2(0.)))+min(max(s.x,s.y),0.);
}
float contact_shadow(sampler2D light_map,vec4 region,vec2 point){
	vec2 uv = (point-region.xy)/region.zw;
	if (any(greaterThan(abs(uv-.5),vec2(.5)))) return 0.;
	float a = textureLod(light_map,uv,0.).a;
	float inside = min(.5-abs(uv.x-.5),.5-abs(uv.y-.5));
	return .74*a*smoothstep(.0,.05,inside);
}
void fragment() {
	vec2 coord = (p-vec2(800.,461.))/vec2(2240.,1120.);
	coord.y += coord.x*.025;
	// The table extends sideways as the room gets wider.
	vec2 map = 1.-abs(mod(coord+.5,2.)-1.);
	vec3 paint = texture(plank,map).rgb;
	// Keep the warm grain legible behind the ink while softening the joints.
	paint = mix(paint,vec3(.61,.79,.74),.44*(1.-smoothstep(.44,.73,paint.g)));
	vec2 brushing = texture(grain,p*vec2(.0014,.0028)).rg-.5;
	vec3 wood = mix(paint,vec3(.66,.82,.80),.22)*vec3(.87,.961,.99);
	wood += (.024+.05*brushing.r+.07*brushing.g);
	float open = daylight_mask(window_light,UV,clock);
	float pool = dot(UV-vec2(.48,.42),UV-vec2(.48,.42));
	vec3 sun = mix(vec3(.71,.83,.88),vec3(1.02,1.005,.954),open);
	wood *= sun*(1.-.12*pool);
	wood += vec3(.047,.024,.004)*open*open;
	vec2 q = p-hoop-vec2(8.,12.);
	float ring = .28*(1.-smoothstep(138.,181.,length(q)));
	float contact = .35*(1.-smoothstep(140.,158.,length(p-hoop)));
	float edge = seam(p-centre-vec2(9.,14.),sheet*.5);
	float dark = .35*(1.-smoothstep(-7.,28.,edge));
	dark += .25*(1.-smoothstep(-4.,10.,seam(p-centre-vec2(4.,6.),sheet*.5)));
	dark = max(dark,max(contact_shadow(spool,workbox,p),contact_shadow(bloom,sprig,p)));
	vec3 shade = vec3(1.)-vec3(1.09,.88,.79)*max(dark,ring+contact);
	ALBEDO = wood*shade;
}
