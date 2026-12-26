shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 xyz;
varying vec3 face;

void vertex() {
	xyz = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	vec2 st = vec2(xyz.x+xyz.z,xyz.y);
	float chips = texture(patina,st*1.13).r;
	float streak = texture(patina,st*vec2(3.6,.37)).r;
	float exposed = pow(max(0.,face.z*.68+face.x*.6),2.);
	float grain = (streak-.49)*.38+(chips-.49)*.36+0.036*exposed;
	float join = abs(fract((xyz.y-.23)/3.2+.5)-.5)*3.2;
	float band = smoothstep(.018,.13,join);
	float light = .54+.42*face.x-.13*face.z;
	float sky = .5+.5*sin(face.z*4.6+face.x*1.2);
	float fresh = smoothstep(.19,.72,COLOR.g);
	float cylinder = 1.0-abs(face.y);
	vec3 reflection = reflect(normalize(xyz-CAMERA_POSITION_WORLD),face);
	float strip = pow(clamp(.5+.5*dot(reflection,normalize(vec3(.75,.23,-.7))),0.,1.),8.);
	float roll = (0.8 + 0.168 * smoothstep(-.46,.93,face.x*0.84+face.z*0.6));
	vec3 paint = COLOR.rgb*(1.+grain)*(.84+.16*band)*mix(1.,roll,cylinder);
	paint = mix(paint,vec3(.43,.23,.12),.48*smoothstep(.67,.83,chips*.59+.41*streak));
	ALBEDO = paint;
	ROUGHNESS = clamp(.41 + grain+.18*fresh,.24,.72);
	METALLIC = .53-.39*fresh;
	float fresnel = pow(1.0-abs(dot(NORMAL,VIEW)),3.);
	EMISSION = paint * mix(vec3(.021,.050,.115),vec3(.185,.106,.053),light)
		+ (.025+.082*fresnel)*vec3(.93,.93,1.)*sky
		+ vec3(.13,.102,.072) * strip * cylinder + vec3(.028,.052,.083) * (.5+.5*reflection.x);
}
