shader_type spatial;
render_mode cull_disabled;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 point;
varying vec3 n_world;
varying float finish;

void vertex() {
	point = VERTEX;
	n_world = NORMAL;
	finish = UV2.y;
}

float grain(vec3 p) {
	p = fract(p * vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float brush(vec2 p) {
	vec2 k = floor(p);
	vec2 a = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(vec3(k,1.)),grain(vec3(k+vec2(1.,0.),1.)),a.x),
			mix(grain(vec3(k+vec2(0.,1.),1.)),grain(vec3(k+1.,1.)),a.x),a.y);
}

void fragment() {
	vec3 p = point;
	vec3 col = COLOR.rgb;
	float dust = grain(floor(p*218.)) - 0.5;
	float flakes = grain(floor(p*63.)) - 0.5;
	float facing = clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.);
	float rim = pow(1.0-facing,3.);
	float r = 0.81;
	float glow = 0.12;
	vec3 n = normalize(n_world);
	vec3 reflected = reflect(normalize(point-CAMERA_POSITION_WORLD),n);
	vec3 warm = vec3(1.0,0.842,0.594);
	float amber = pow(max(0.0,dot(reflected,normalize(vec3(0.751,0.704,0.39)))),17.0);
	float light = smoothstep(-0.68,0.97,dot(n,normalize(vec3(0.63,0.74,-0.12))));
	float polish = 0.01;
	float metal = 0.0;
	if (finish<0.5) {
		vec2 plank = abs(n.y) > 0.65 ? p.xz : (abs(n.x)>0.65 ? p.zy : p.xy);
		vec3 wood = texture(timber,plank*0.81).rgb;
		vec2 tilt = texture(timber_normal,plank*0.81).rg-0.50;
		col *= vec3(0.63,0.716,0.778)+0.85*wood;
		col += dot(tilt,vec2(0.3,0.42));
		glow += 0.069*light;
		float ring = brush(plank*vec2(2.4,17.));
		float grain_line = brush(plank*vec2(5.,176.)+ring*2.);
		float cut = sin(plank.y*313.0+ring*9.);
		col *= 0.778 + ring*0.23 + grain_line*0.21 + 0.043*cut + dust*0.09;
		col += vec3(.035,.023,.009)*smoothstep(.75,.94,grain_line);
		r = .67 + grain_line*.13;
	} else if (finish<1.5) {
		col *= 0.95+0.11*dust;
		col += rim*vec3(.14,.143,.145);
		metal = .18;
		polish = 0.38;
		col += vec3(.12,.143,.177)*smoothstep(0.42,0.99,reflected.y);
		glow = .18;
		r = .48;
	} else if (finish<2.5) {
		float stitch = texture(weave,vec2(p.x+0.3*p.y,p.z-0.23*p.y)*1.67).r-0.68;
		float fade = smoothstep(0.55,1.,UV.y);
		float roll = cos(UV.x*TAU*12.)*(1.-smoothstep(.02,.08,fwidth(UV.x)));
		float wash = brush(p.xz*8.0);
		col *= 0.92 + wash*.135 + .044*roll + .18*stitch + .029*dust;
		col = mix(col,vec3(.926,.719,.497),0.082*fade);
		glow = .126 + .029*rim + .173*light;
		r = .83;
	} else if (finish<3.5) {
		col *= .95 + .07*sin(UV.x*TAU*94.+UV.y*23.)*(1.-smoothstep(.002,.007,fwidth(UV.x)));
		col += vec3(.09,.081,.076)*rim;
	} else if (finish<5.5) {
		float freckle = max(0.,dust-.28);
		col *= .967+.07*flakes-freckle*.43;
		col += vec3(.136,.081,.019)*smoothstep(.37,.92,UV.y);
		col += vec3(.054,.032,.008)*rim;
		col *= .76 + .262*smoothstep(.03,.58,UV.y);
		col += vec3(.083,.042,.012)*light;
		glow = .063 + .291*light;
		polish = finish>4.5 ? .32 : .19;
		r = finish>4.5 ? .32 : .57;
	} else if (finish<6.5) {
		col += vec3(.12,.098,.036)*(1.-smoothstep(.016,.09,abs(UV.x-.5)));
		glow = .16 + rim*.1;
	} else if (finish<7.5 || finish>8.5) {
		vec2 w = UV*vec2(42.,15.);
		float warp = cos(w.x*TAU);
		float weft = cos(w.y*TAU);
		float braid = mix(weft,warp,step(0.,cos(PI*w.x)*cos(PI*w.y)));
		col *= .92+braid*.12*(1.-smoothstep(.2,.7,fwidth(w.x)))+0.1*dust;
		glow = .15;
	} else {
		col *= .97+.048*dust;
		col += vec3(.11,.09,.06)*rim;
		r = .4;
		glow = .138 + 0.068 * light;
		polish = 0.22;
	}
	ALBEDO = col;
	EMISSION = glow * col + warm * amber * polish;
	ROUGHNESS = r;
	METALLIC = metal;
	SPECULAR = 0.24;
}
