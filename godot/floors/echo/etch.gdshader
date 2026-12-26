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

void vertex() {
	station = UV2.x;
	pen = UV2.y;
	vec3 pivot = vec3(0.,1.38,0.);
	vec3 ray = normalize(vec3(.261,.477,-.924));
	vec3 p = VERTEX - pivot;
	float u = smoothstep(.016,.91,station);
	float turn = .678 * u * (1.-smoothstep(.02,.91,tide));
	float c = cos(turn), s = sin(turn);
	vec3 q = c*p + s*cross(ray,p) + (1.-c)*dot(p,ray)*ray;
	VERTEX = pivot + q;
	site = p;
	taper = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
}

void fragment() {
	vec2 p = vec2(site.x+.53*site.z, site.y-.71*site.z);
	float fine = texture(plaster,p*.751).r;
	float tooth = texture(fleck,p*.144).r;
	float wash = texture(fleck,site.xy*.38+vec2(.004,.002)*clock).r;
	float cross_hatch = texture(plaster,p*vec2(.171,2.737)).r;
	float texture_value = clamp(.38 + .51*fine + .61*tooth,.4,1.25);
	float reach = smoothstep(station*.78,station*.78+.23,tide);
	float pulse = exp(-abs(front-station)*16.) * smoothstep(0.,.27,tide);
	float tracery = .225 + .59*reach + .28*pulse;
	float key = abs(dot(normalize(NORMAL),normalize(vec3(.29,.87,.41))));
	float chalk = max(.035,.26*fine + .51*tooth + .21*cross_hatch-.281);
	vec3 wall = vec3(.017,.054,.117) + vec3(.046,.153,.219)*chalk;
	wall += COLOR.rgb*(.13+.15*key)*texture_value;
	wall += vec3(.027,.088,.12)*reach*(.54+key);
	float haze = smoothstep(3.,35.,-taper);
	float home = pow(station,4.);
	vec3 edge = mix(COLOR.rgb,vec3(.921,.735,.48),home*(.64+.36*arrival));
	float silver = .38 + .42*texture_value + .19*key;
	vec3 line = edge * silver * (tracery + .27*flash) * (.79+.15*haze);
	vec3 result = mix(wall,wall*.31+line,pen);
	result += vec3(.113,.062,.014)*home*(.35+tide*.68);
	result += vec3(.033,.089,.145)*pulse;
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
