shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec2 air;
uniform vec2 pinch;
uniform vec2 relay = vec2(-1.,0.);
varying float flood;
varying flat float ordinal;
uniform vec2 frame = vec2(1600.,900.);
uniform sampler2D swimmers : source_color, filter_linear, repeat_disable;
uniform vec2 undertow;
uniform sampler2D loops : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
varying float cut;
varying float inside;
varying float depth;
varying vec3 world_n;
varying vec3 spot;

vec2 pressure(float s, float v, float t) {
	float phase = 1.63*t + 1.21*s + 2.11*v + 0.36*sin(2.13*t+s*3.);
	float main = sin(phase);
	float fold = sin(25.*s+4.2*v+main*1.7)+.24*cos(47.*s-2.*v+t);
	return vec2(v*(.118*main+.117*air.y+.018*fold)+.032*sin(3.14*v),v*(.056*main*main+.064*air.y));
}

void vertex() {
	ordinal = floor(UV2.y/8.);
	float section = UV2.y-ordinal*8.;
	cut = floor(section + 0.5) - 1.;
	inside = step(section,cut+1.);
	float order = ordinal<=3. ? abs(ordinal-2.)+.18*step(2.5,ordinal) : ordinal;
	float delay = .127*order;
	float local_time = relay.x-delay;
	flood = relay.y*smoothstep(0.,.23,local_time)*(1.-smoothstep(.26,1.31,local_time));
	float x = COLOR.a*2.-1.;
	vec3 axis = vec3(x,0.,sqrt(max(.0,1.-x*x)));
	vec3 tangent = vec3(axis.z,0.,-axis.x);
	float along = dot(tangent,VERTEX);
	float d = UV2.x;
	vec2 p = pressure(along,d,air.x);
	vec2 dx = (pressure(along+.0005,d,air.x)-p)*2000.;
	vec2 dy = (pressure(along,d+.0005,air.x)-p)*2000.;
	// Normal transport from the derivatives of the wind field. Only the
	// hanging length moves. No displacement along the rope axis is possible.
	float normal_out = dot(axis,NORMAL);
	float up = (NORMAL.y + dy.x*normal_out) / max(.5,1.-dy.y);
	world_n = normalize(axis*normal_out + tangent*(dot(NORMAL,tangent)-dx.x*normal_out-dx.y*up) + vec3(0,up,0));
	VERTEX += axis * p.x + vec3(0.,p.y,0.);
	VERTEX += (axis*.25+vec3(0.,.24,0.))*d*d*flood;
	world_n=normalize(world_n+vec3(0.,.4*d*flood,0.));
	if (ordinal==2.) {
		float tug=pinch.x*d*d*(.7+.23*cos(8.*UV.x));
		VERTEX+=axis*tug*.32+vec3(0.,.39*tug,0.);
		world_n=normalize(world_n+vec3(0.,.31*tug,0.));
	}
	NORMAL = normalize((VIEW_MATRIX*vec4(world_n,0.)).xyz);
	spot = VERTEX;
	depth = -(MODELVIEW_MATRIX * vec4(VERTEX,1.)).z;
}

float strand(float dist, float radius) {
	return 1.-smoothstep(0.,max(radius,fwidth(dist)),abs(dist));
}

float stitch_line(vec2 uv) {
	float pitch = uv.x*115.;
	float blur = max(.001,.5*fwidth(pitch));
	float running = 1.-smoothstep(.36-blur,.36+blur,abs(fract(pitch)-.5));
	return strand(uv.y-.037,.0019)*mix(running,.72,smoothstep(.12,.43,blur));
}

float silk_edge(float d) {
	float width = max(.0001,.66*fwidth(d));
	return 1.-smoothstep(-width,width,d);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	vec2 st = UV * (cut==1. ? vec2(1.9,1.75) : vec2(2.88,3.4)) + vec2(.033*sin(v*4.),.1);
	float grain = clamp((texture(loops,st).r-.697)*3.2,-.099,.069);
	vec2 twist = texture(weave,st).rg-.5;
	vec3 n = normalize(normalize(world_n) + vec3(twist*1.69,0.0));
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float silk = abs(dot(n,normalize(vec3(.72,.67,-.39))));
	float sky = .60+.4*n.y;
	float drape = max(0.,dot(n,normalize(vec3(.96,.2,.34))));
	float backlit = pow(1.-abs(dot(NORMAL,VIEW)),2.5);
	float side = min(u,1.-u);
	float waist = min(v,1.-v);
	float bias = .021+.011*(1.-smoothstep(.0,.4,v));
	float rib = min(waist / bias,side/.022);
	float lip = strand(rib-1.,.16) + strand(rib-1.47,.11)*.64;
	vec3 pigment = COLOR.rgb;
	if (cut==3.) {
		float band = abs(fract(v*7.7)-.5);
		pigment = mix(pigment,vec3(.166,.379,.535),.69*(1.-smoothstep(.145,.163,band)));
	} else if (cut==4.) {
		float warp = step(.54,fract(u*6.8))+step(.5,fract(v*5.4));
		pigment = mix(pigment,vec3(.72,.27,.19),.31*warp);
	} else if (cut==1.) {
		float collar = (1.-smoothstep(.027,.035,v))*(1.-smoothstep(.25,.29,abs(u-.5)));
		pigment *= 1.0-.33*collar;
		float cuff = strand(side-.029,.007)*smoothstep(.072,.16,v)*(1.-smoothstep(.27,.31,v));
		pigment = mix(pigment,vec3(1.,.847,.6),.68*cuff);
		// A little stitched sail on the child's shirt.
		vec2 sail = (UV-vec2(.69,.465))*vec2(.76,.81);
		float fabric = max(silk_edge(abs(sail.x-.011-.19*sail.y)-.024-.39*sail.y),
			silk_edge(abs(sail.x+.036+.27*sail.y)-.018-.43*sail.y))*silk_edge(sail.y);
		float hull = silk_edge(abs(sail.x)-.071+1.04*sail.y)*silk_edge(abs(sail.y-.0195)-.0105);
		float embroidery = .92+.054*sin(u*590.)*(1.-smoothstep(1.,3.,fwidth(u)*590.));
		pigment = mix(pigment,vec3(1.,.933,.736),fabric*embroidery);
		pigment = mix(pigment,vec3(.13,.31,.42),hull);
		if (ordinal==2.) {
			float placket = smoothstep(.08,.18,v)*(1.-inside);
			pigment *= 1.+placket*(.11*strand(u-.5,.019)-.24*strand(abs(u-.5)-.018,.004));
			vec2 pin = vec2((u-.5)*.56,mod(v-.11,.119)-.059);
			pigment = mix(pigment,vec3(.53,.62,.66),placket*strand(length(pin)-.009,.005));
		}
	}
	float rib_light = .057*lip-.184*strand(rib-.79,.20)+.162*stitch_line(UV);
	float seam = .79+.21*smoothstep(.0,.066,side);
	float fold = 1.-.13*inside-.14*(1.-smoothstep(.0,1.,rib));
	float occlusion = 1.-.16*exp(-abs(v-.01)*15.);
	// The lower lip shades the inside of the collar in cloth coordinates.
	if (cut<1.5) {
		float neck = cut==1. ? .255 : .345;
		float opening = sqrt(max(0.,1.-pow(abs(u-.5)/neck,2.)));
		float lip_at = (cut==1. ? .116 : .157)*opening;
		occlusion -= inside*.28*opening*exp(-abs(v-lip_at)*21.);
	}
	float weave_shadow = 1.-.184*smoothstep(.53,.90,pigment.g);
	vec3 cotton = pigment*fold*seam*(occlusion+grain+rib_light)*weave_shadow;
	float tension = sin(23.1*u+4.21*v+sin(spot.y*2.5));
	cotton *= .98+.052*tension;
	ALBEDO = cotton*vec3(.97,.966,.94);
	float sun = .61*silk+.24*drape;
	EMISSION = cotton * (vec3(.04,.048,.076)*sky+vec3(.29,.175,.09)*sun) +
		vec3(.084,.046,.022)*backlit + vec3(.042,.036,.033)*smoothstep(8.,32.,depth);
	if (flood>.001) {
		float light = flood*smoothstep(.0,.42,v+.12*sin(14.*u+7.*relay.x));
		ALBEDO = mix(ALBEDO,vec3(.04,.48,.61),light*.82);
		EMISSION += vec3(.13,.62,.7)*light*(.69+.24*cos(21.*v-7.*air.x+3.*sin(u*6.)));
	}
	if (pinch.y>.01 && ordinal==2.) {
		vec2 stage=.5+(SCREEN_UV-.5)*frame/vec2(1600.,900.);
		vec4 image=texture(swimmers,stage);
		float caustic=sin(22.*spot.y+5.*spot.x-air.x*3.+sin(u*15.+air.x));
		float wave=smoothstep(.13,.41,v+.13*pinch.x+.049*caustic)*(.08+.92*min(1.,pinch.x));
		ALBEDO=mix(ALBEDO,vec3(.035,.48,.57),.61*wave);
		EMISSION+=vec3(.2,.59,.64)*wave*(.41+.39*exp(-abs(caustic)*6.));
		ALBEDO*=1.-image.a;
		EMISSION=EMISSION*(1.-image.a)+image.rgb;
	}
	// Travelling light from the whale reaches only the near clothesline.
	if (undertow.y > 0.0 && spot.z > -6.) {
		float ahead = spot.x - undertow.x;
		float pass = undertow.y*exp(-2.71*ahead*ahead);
		float ripple = sin(17.*spot.y+3.8*spot.x+air.x*5.5+1.7*sin(12.*u+v*3.));
		float glint = exp(-8.1*abs(ripple+sin(13.*spot.x-air.x*2.)*.7));
		vec3 foam = vec3(.09,.773,.912)*(.76+.2*ripple)+vec3(.8,.95,.95)*glint;
		ALBEDO = mix(ALBEDO,vec3(.035,.54,.72),pass*.84);
		EMISSION += foam*pass*.79;
	}
}

void light() {
	float wrap = .26+.74*abs(dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*wrap*(.75+.25*ATTENUATION)*.29/PI;
}
