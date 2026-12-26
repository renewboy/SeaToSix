shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 normal;
varying float length_px;
void vertex(){
	normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	length_px = length(MODEL_MATRIX[0].xyz)*100.;
}
void fragment(){
	vec3 n = normalize(normal);
	float lambert = clamp(.46+.54*dot(n,vec3(.68,.68,.26)),.0,1.);
	vec3 col = COLOR.rgb;
	if (UV2.x>.5) {
		float ply = sin((UV.x*length_px+1.74*UV.y)*1.14);
		col *= 1.+.155*ply;
	} else if (col.r>.55) {
		col += .76*(texture(oak,UV*vec2(.37,.24)).rgb-vec3(.192,.112,.072));
	}
	float light = pow(max(.0,dot(n,normalize(vec3(.33,.36,.79)))),11.);
	ALBEDO = col*(vec3(.45,.42,.45)+vec3(.84,.77,.69)*lambert)+vec3(.41,.34,.23)*light;
}
