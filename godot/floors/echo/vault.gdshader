shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_mix, depth_prepass_alpha;
uniform sampler2D lime : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D granite : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float shine;
varying vec3 local;
void vertex() {local=VERTEX;}

void fragment() {
	vec2 p = local.xy + vec2(.7,.6)*local.z;
	float grain = texture(lime,p*.71).r;
	float wash = texture(granite,p*.46).r;
	float u = UV.y;
	float a = UV.x + .041*sin(u*3.63);
	float joints = abs(fract(a*22.)-.5);
	float width = max(.038,fwidth(a)*21.);
	float seam = 1.-smoothstep(0.,width,joints);
	float trim = abs(u-.67);
	float line = 1.-smoothstep(.0,max(.018,fwidth(u)),trim);
	float patina = .529 + grain*.342 + wash*.637;
	vec3 dusk = vec3(.049,.147,.219)*patina;
	vec3 colour = mix(vec3(.487,.268,.139),vec3(.227,.283,.327),smoothstep(-.72,.43,local.y));
	float golden = (1.-smoothstep(.134,.912,u)) * (.38+.56*shine);
	colour = mix(dusk,colour*patina,golden);
	float lamp = exp(-.63*length(p-vec2(.0,1.02)));
	colour += vec3(.966,.532,.209)*lamp*(.18+.59*shine);
	colour += vec3(.47,.648,.716)*(seam*.163+line*.48)*smoothstep(.216,.48,u);
	ALPHA = (1.-smoothstep(.602,.991,u))*smoothstep(.0,.39,shine);
	ALBEDO = OUTPUT_IS_SRGB ? colour : pow(colour,vec3(2.2));
}
