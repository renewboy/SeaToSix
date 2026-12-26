shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 xyz;
varying vec3 face;


void vertex() {
	xyz = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

// The low-frequency layer follows the paint vertically. Two projections keep
// the grain continuous around the tube without a stretched seam at the back.
float wash(vec2 p, float y, vec2 sc, float w) {
	float a = texture(patina,vec2(p.y,y)*sc).r;
	float b = texture(patina,vec2(p.x,y)*sc+vec2(.32,.61)).r;
	return (mix(a,b,w) - .488) * 7.6;
}

void fragment() {
	vec3 n = normalize(face);
	float age = UV.y > .01 ? UV.y : COLOR.a;
	vec2 p = UV2;
	vec2 at = p + vec2(.812,-.391)*age;
	float y = xyz.y + 2.21*age;
	float side = n.z*n.z;
	float fleck = wash(at,y,vec2(2.4,2.5),side);
	float cloud = wash(at,y,vec2(.76,.36),side);
	float run = wash(at,y,vec2(2.26,.069),side);
	float dust = clamp(.55+.53*cloud+.22*fleck,.0,1.);
	float trail = smoothstep(-.55,.94,run+.26*fleck);
	float painted = step(.56,COLOR.g)*step(.01,UV.y);
	float sun = smoothstep(-.32,.93,dot(n,normalize(vec3(.8,.45,-.37))));
	float chalk = age * sun * (.62+.35*dust);
	// Heights are measured down from each roof. Three drip edges per floor.
	vec3 below = mod(vec3(.175,.524,2.354) - UV.x + .017,3.2) - .017;
	float d = min(below.x,min(below.y,below.z));
	float foot = 1.0-smoothstep(.12,.94,xyz.y + .109*cloud+.093*run);
	float collar = exp(-abs(d)*37.);
	float drip = smoothstep(-.01,.024,d)*exp(-max(d,0.)*(4.2-2.6*trail));
	float mineral = smoothstep(.31,.79,.74*trail+.30*dust+.18*fleck);
	float oxide = (.41*collar+.43*drip*mineral+.104*mineral+.32*foot*dust)*age;
	float grit = (.108*cloud+.094*run+.066*fleck)*(.48+.62*age);
	vec3 paint = mix(COLOR.rgb,vec3(.85,.82,.73),painted*chalk*.46);
	paint *= 1.+grit-.145*age-.13*foot-.12*collar*painted;
	paint = mix(paint,vec3(.30,.192,.104),oxide*painted);
	// Brass at the bolts, oxidised edges on the painted metal clamps.
	float metal = 1.-painted;
	float verdigris = smoothstep(.21,.85,.74*cloud+.4*fleck);
	paint = mix(paint,vec3(.32,.37,.31),metal*age*verdigris*.30);
	paint *= .83 + .165*smoothstep(-.46,.93,n.x*.84+n.z*.6);
	vec3 reflection = reflect(normalize(xyz-CAMERA_POSITION_WORLD),n);
	float strip = pow(clamp(.5+.5*dot(reflection,normalize(vec3(.75,.23,-.7))),0.,1.),8.);
	float roll = 1.-abs(n.y);
	float fresnel = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	ALBEDO = paint;
	ROUGHNESS = clamp(.33+.18*painted+age*(.15+.12*dust)+oxide-.062*trail,.29,.84);
	METALLIC = mix(.49,.085,painted);
	EMISSION = paint*mix(vec3(.021,.047,.096),vec3(.158,.1,.054),sun)
		+ (.013+.059*fresnel)*vec3(.93,.93,1.)*(.5+.5*sin(n.z*4.6+n.x*1.2))
		+ vec3(.106,.086,.058) * strip * roll * (1.-.68*age)
		+ vec3(.019,.04,.068) * (.5+.5*reflection.x);
}
