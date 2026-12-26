shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D plaster : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fleck : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tide;
uniform float front;
uniform float clock;
uniform float arrival;
uniform float flash;
varying vec3 site;
varying float station;
varying float pen;
varying float taper;
varying float coverage;

void vertex() {
	station = UV2.x;
	pen = float(UV2.y>0.);
	vec3 pivot = vec3(0.,1.38,0.);
	vec3 ray = normalize(vec3(.261,.477,-.924));
	vec3 p = VERTEX - pivot;
	// Evaluate the curl continuously at shared positions, including the septa.
	float d = max(1.,dot(p,vec3(.0,.2065,-.97845)));
	float joint = clamp((log(d/5.3)/.128+1.52)/18.79,.0,1.);
	float u = smoothstep(.016,.91,joint);
	float turn = .598 * u * (1.-smoothstep(.02,.91,tide));
	float c = cos(turn), s = sin(turn);
	vec3 q = c*p + s*cross(ray,p) + (1.-c)*dot(p,ray)*ray;
	VERTEX = pivot + q;
	site = p;
	taper = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
	// Conserve line energy below a pixel by enlarging the tube, then attenuating
	// its contrast. This keeps distant rails continuous during the push-in.
	float pixel = max(.0001,-2.*taper/(PROJECTION_MATRIX[1].y*VIEWPORT_SIZE.y));
	float radius = max(UV2.y,.58*pixel);
	coverage = mix(1.,pow(clamp(UV2.y/radius,0.,1.),.68),pen);
	VERTEX += NORMAL*(radius-UV2.y)*pen;
}

void fragment() {
	vec2 p = vec2(site.x+.53*site.z,site.y-.71*site.z);
	float fine = texture(plaster,p*.68).r;
	float tooth = texture(fleck,p*.197).r;
	float wash = texture(fleck,site.xy*.167+vec2(.003,.002)*clock).r;
	float hatching = texture(plaster,p*vec2(.171,2.737)).r;
	float colour = clamp(.22+.48*fine+.89*tooth,.51,1.25);
	float reach = smoothstep(station*.78,station*.78+.23,tide);
	float pulse = exp(-abs(front-station)*18.)*smoothstep(0.,.27,tide);
	float key = abs(dot(normalize(NORMAL),normalize(vec3(.29,.87,.41))));
	float chalk = max(.03,.39*fine+.62*tooth+.31*hatching-.376);
	vec3 wall = vec3(.009,.041,.091) + vec3(.037,.117,.191)*chalk;
	wall += COLOR.rgb*(.098+.11*key)*colour;
	wall += vec3(.039,.112,.158)*reach*(.6+key)*(.54+wash);
	float haze = smoothstep(4.,35.,-taper);
	float home = pow(station,4.);
	vec3 edge = mix(COLOR.rgb,vec3(.961,.786,.544),home*(.49+.43*arrival));
	float silver = .43+.53*colour+.084*key;
	float tracery = .237+.692*reach+.47*pulse;
	vec3 line = edge*silver*(tracery+.23*flash)*(.782+.19*haze);
	vec3 result = mix(wall,line+wall*.26,pen*coverage);
	result += vec3(.139,.074,.018)*home*(.32+tide*.71);
	result += vec3(.047,.106,.139)*pulse;
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
