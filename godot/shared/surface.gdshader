shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec4 tint : source_color = vec4(1.);
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 finish;
uniform vec3 offset;
uniform bool timber;
varying vec3 plank;
varying vec3 local_n;
varying mat3 frame;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	plank = VERTEX * size * finish.z + offset;
	local_n = NORMAL / max(size,vec3(.0001));
	frame = mat3(MODELVIEW_MATRIX) * mat3(vec3(1./size.x,0.,0.),vec3(0.,1./size.y,0.),vec3(0.,0.,1./size.z));
}
void fragment() {
	vec3 n = normalize(local_n);
	vec3 w = n*n;
	w *= w;
	w /= max(.0001,w.x+w.y+w.z);
	vec3 p = plank;
	float wood = float(timber);
	p.x *= 1.-.61*wood;
	vec3 map = texture(pigment,p.zy).rgb*w.x+texture(pigment,p.xz).rgb*w.y+texture(pigment,p.xy).rgb*w.z;
	vec2 dx = texture(grain,p.zy).rg-.5;
	vec2 dy = texture(grain,p.xz).rg-.5;
	vec2 dz = texture(grain,p.xy).rg-.5;
	vec3 slope = vec3(0.,dx.y,dx.x)*w.x+vec3(dy.x,0.,dy.y)*w.y+vec3(dz,0.)*w.z;
	NORMAL = normalize(frame*(n+finish.w*3.3*(slope-n*dot(n,slope))));
	float v = clamp(map.r - mix(.485,.40,wood),-.21,.21);
	vec3 color = tint.rgb*COLOR.rgb;
	color *= 1.+v*(.43+finish.w*3.1);
	color *= mix(vec3(1.),.73+.56*map,wood);
	ALBEDO = color;
	ROUGHNESS = clamp(finish.x-.37*v,.17,.97);
	METALLIC = finish.y;
	float rim = pow(1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.),3.);
	EMISSION = color*vec3(.057,.05,.058)+vec3(.12,.16,.18)*rim*(1.-finish.x);
}
