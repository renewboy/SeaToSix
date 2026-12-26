shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float heat;
varying float fresnel;
varying vec3 p;

void vertex() {
	p = VERTEX;
	float t = clock*.78+UV2.x;
	VERTEX.x += (.12+.25*heat)*sin(t+VERTEX.y*2.)+.09*VERTEX.y;
	VERTEX.z += (.1+.17*heat)*cos(t+VERTEX.y);
	fresnel = abs(dot(normalize(mat3(MODELVIEW_MATRIX)*NORMAL),normalize(-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz)));
}
void fragment() {
	vec2 uv = p.xy*vec2(.44,.36)+vec2(p.z*.33,-clock*.19);
	float broad = texture(waves,uv).b;
	float curl = texture(waves,uv*1.6+vec2(broad*.19,-clock*.063)).r;
	ALBEDO = mix(vec3(.97,.67,.49),vec3(1.,.99,.839),curl);
	ALPHA = (.056+.186*heat)*smoothstep(.16,.74,fresnel)*smoothstep(.18,.62,broad*.61+.49*curl)*(1.-smoothstep(1.82,3.76,p.y));
}
