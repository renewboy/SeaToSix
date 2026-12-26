shader_type canvas_item;
render_mode unshaded;

// Broken dry paint marks are applied in the render plane, independently of
// the building materials. Keep the horizon and the fabric in separate passes.
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float distance_out;
uniform float breeze;

float luma(vec3 c) { return dot(c, vec3(0.252,0.63,0.118)); }

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 p = UV/px;
	float grain = texture(paper, p*vec2(0.0027,0.0053)).r;
	float cool = texture(paper, UV * vec2(2.5,2.07)+vec2(0.14,0.18)).r;
	float bristle = texture(paper,vec2(p.x*0.0011+p.y*0.00071,-p.x*0.0014+p.y*0.0023)).r;
	vec2 stroke = vec2(1.6,0.38) * (grain-0.5) + vec2(0.54,1.35) * (bristle-0.5);
	vec2 at = UV + px*stroke*0.80;
	vec3 mid = texture(TEXTURE,at).rgb;
	vec3 pool = vec3(0.);
	vec3 light = vec3(0.);
	float near = (1.0-smoothstep(0.21,0.57,UV.x)) * smoothstep(0.55,0.94,UV.y) * (1.0-distance_out);
	float r = 0.77+near*1.25;
	for(int i=0; i<6; i++) {
		float a = float(i)*1.0472;
		vec2 u = vec2(cos(a),sin(a))*px;
		vec3 sample1 = texture(TEXTURE,at+u*r).rgb;
		pool += sample1;
		vec3 sample2 = texture(TEXTURE,at+u*4.9).rgb;
		light += sample2 * smoothstep(0.61,0.98,luma(sample2));
	}
	vec3 col = mix(mid,pool/6.0,0.49+0.36*near);
	float lit = luma(col);
	float shadow = (1.-smoothstep(0.26,0.78,lit));
	float red = (1.-smoothstep(0.04,0.35,col.b-col.r));
	vec3 peach = vec3(1.,0.705,0.517);
	vec3 veil = mix(vec3(0.356,0.504,0.698), vec3(0.993,0.689,0.501), smoothstep(0.16,0.85,lit));
	col = mix(col,veil, 0.061 + shadow*0.083);
	float daylight = smoothstep(0.00,0.68,lit);
	col += vec3(0.063,0.027,0.001) * red * daylight;
	col += vec3(0.004,0.029,0.084)*shadow;
	col += vec3(0.119,0.074,0.023)*light/6.0;
	vec2 sky = (UV-mix(vec2(.795,.708),vec2(.55,.535),distance_out))*vec2(2.15,1.52);
	float scatter = exp(-dot(sky,sky)*5.3);
	col += scatter*peach*0.096;
	col = mix(col, vec3(0.956,0.789,0.78),scatter*(0.109-0.080*distance_out));
	col += (grain-0.5)*0.013 + (bristle-0.5)*0.026 + (cool-0.5)*vec3(0.034,0.016,0.012);
	// Dapple the lower walls with reflected ripples from the moving laundry.
	vec2 q = (UV+vec2(0.004*clock,0.013*clock))*vec2(4.2,4.87);
	float sheen = abs(texture(paper,q+0.13*sin(q.yx+clock*0.17)).r-0.5);
	col += vec3(0.24,0.263,0.22)*smoothstep(0.37,0.74,UV.y)*red*shadow
		*exp(-sheen*27.0)*(0.21+0.66*breeze);
	col = mix(vec3(luma(col)),col,1.076);
	// Compress the high end of the sunlit plaster without flattening shaded tile.
	vec3 shoulder = max(vec3(0.0),col-0.871);
	col -= shoulder*shoulder/(shoulder+0.19);
	COLOR = vec4(col,1.);
}
