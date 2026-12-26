shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Poly Haven CC0 maps and their creators are listed in materials/Credits.txt.
// The two seamless turbulence maps are generated in coast.gd and cove.gd.
uniform sampler2D bedrock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fissures : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stucco : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform sampler2D leaves : repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D contact : repeat_disable, filter_linear_mipmap;
uniform vec4 fronts[6]; // centre x, eave y, front z, half-width
uniform vec2 gables[6]; // rise above the eave, wall height
uniform bool canopy;
uniform float clock;
uniform float wind;
varying vec3 site;
varying vec3 normal_world;
varying float canopy_level;
varying flat float surface;

void vertex() {
	surface = UV.x;
	canopy_level = 0.;
	if (canopy) {
		vec3 seed = MODEL_MATRIX[3].xyz;
		vec2 sample_pos = seed.xz*.25 + VERTEX.xz*.129 + VERTEX.y*.089;
		float fluff = textureLod(leaves,sample_pos,1.7).r - .5;
		canopy_level = VERTEX.y*.5+.5;
		float clusters = sin(7.1*VERTEX.x+seed.z) * cos(5.1*VERTEX.y+seed.x);
		VERTEX *= 1. + .321*fluff + .109*clusters;
		VERTEX.y += .071*sin(seed.x+VERTEX.z*6.);
		NORMAL = normalize(NORMAL+vec3(.29*clusters,.55*fluff,-.37*clusters));
		VERTEX.x += canopy_level * (.033 + wind*.052) * sin(clock*1.41 + seed.x*.93 + seed.z*.61);
	}
	site = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 rock_color(vec3 p, vec3 weights) {
	return texture(bedrock,p.zy).rgb*weights.x
	     + texture(bedrock,p.xz).rgb*weights.y
	     + texture(bedrock,p.xy).rgb*weights.z;
}

// Soft shade under the eaves beyond the directional shadow distance.
// Distances use the same dimensions as the sill, balcony and doorway meshes.
float shelter(vec3 p) {
	float shade = 0.;
	for (int i=0;i<6;i++) {
		vec4 f = fronts[i];
		float x = p.x-f.x;
		float dx = abs(x);
		float h = gables[i].y;
		if (abs(p.z-f.z)>.105 || dx>f.w+.01) continue;
		float top = f.y-p.y;
		float roof = top+gables[i].x*(1.-dx/f.w);
		float margin = exp(-abs(f.w-dx-.132)*13.);
		shade = max(shade,.42*exp(-abs(roof-.105)*3.4)+.14*margin);
		float ledge = h-1.26+.47;
		float sill = abs(x-f.w*.444);
		float door = abs(x+f.w*.42);
		shade += .31*exp(-abs(top-h+1.719)*7.)*(1.-smoothstep(.50,.63,door));
		shade += .3*exp(-abs(top-ledge-.15)*10.)*(1.-smoothstep(.399,.54,sill));
		shade += .21*exp(-abs(sill-.582)*12.)*(1.-smoothstep(.44,.58,abs(top-h+1.26)));
		if (h>3.4) {
			shade += .47*exp(-abs(top-1.94)*2.93)*(1.-smoothstep(.82,.98,dx/f.w));
			shade += .19*exp(-abs(top-1.55)*9.)*(1.-smoothstep(.42,.58,abs(dx-f.w*.5)));
		}
	}
	return 1.-min(.61,shade);
}

void fragment() {
	vec3 eye = normalize(CAMERA_POSITION_WORLD-site);
	vec3 n = normalize(normal_world);
	if (dot(eye,n)<0.) { n = -n; }
	vec3 sun = normalize(vec3(.82,.61,-.47));
	vec3 diffuse = COLOR.rgb;
	vec3 albedo = diffuse;
	vec3 emissive = vec3(0.);
	float occlusion = 1.;
	float gloss = 0.;
	float distance_m = distance(CAMERA_POSITION_WORLD,site);
	vec2 face = vec2(site.x+site.z*.57,site.y-site.z*.19);
	float stain = texture(weather,face*.033).r;
	float coarse = texture(weather,site.xz*.009 + site.y*.026).r;
	float detail = texture(weather,face*.19).r;
	float height = site.y+1.;
	if (canopy) {
		float leaf = texture(leaves,face*.29+stain*.05).r;
		float fleck = texture(leaves,face*.46 + vec2(.6,.1)).r;
		float sunpatch = smoothstep(.21,.79,coarse*.63+leaf*.48+canopy_level*.19);
		albedo = mix(diffuse*.78, diffuse*vec3(1.41,1.18,.83)+vec3(.046,.052,.027),sunpatch);
		albedo *= .54+.55*leaf+.36*fleck;
		occlusion = .47+.55*smoothstep(.09,.77,canopy_level);
		emissive = vec3(.154,.113,.045)*pow(1.-max(dot(n,eye),.0),2.7)*sunpatch;
		n = normalize(n+vec3(detail-.5,leaf-.45,stain-.5)*.41);
	} else if (surface<1.5) {
		vec3 w = pow(abs(n),vec3(4.));
		w /= max(.0001,w.x+w.y+w.z);
		vec3 stone = rock_color(site/2.7,w);
		vec3 cliff = rock_color(site/14.1,w);
		vec2 rough = texture(fissures,face*.132).rg*2.-1.;
		n = normalize(n+vec3(rough.x,rough.y,.0)*.52);
		float moss = smoothstep(.29,.65,stain*.51+coarse*.61+cliff.r*.22);
		vec3 granite = mix(stone,cliff,.64)*vec3(.88,.912,.973);
		float shelf = smoothstep(.31,1.58,height+cliff.r-.38);
		albedo = mix(vec3(.192,.19,.213),granite,.44 + .56*shelf);
		if (surface<.5) {
			float grass = smoothstep(.32,.78,n.y+.37*(detail-.5));
			vec3 scrub = mix(vec3(.105,.247,.197),vec3(.53,.534,.244),moss);
			albedo = mix(albedo,scrub,grass*shelf*(.64+.34*moss));
			albedo *= .54 + .61 * coarse;
			float pine_shade = texture(contact,vec2(site.x+116.,-site.z-150.)/256.).r;
			albedo = mix(albedo,vec3(.045,.116,.124),pine_shade*.81);
			occlusion = .63 + .41 * shelf;
		}
		gloss = .24*(1.-shelf);
		albedo *= 1.0-.108*(1.-shelf);
	} else if (surface<2.5) {
		vec2 wall = vec2(abs(n.x) > .77 ? site.z : site.x, -site.y);
		vec3 paint = texture(stucco,wall*.52).rgb;
		float weathering = texture(weather,wall*vec2(.18,.08)).r;
		albedo *= .394 + .72*paint + (weathering-.5)*.32;
		float groove = abs(fract(site.y*3.3+.048*stain)-.5);
		float masonry = 1.-smoothstep(.17,.44,fwidth(site.y)*3.3);
		albedo *= 1.-.132*(1.-smoothstep(.017,.084,groove))*masonry;
		occlusion = .62+.38*smoothstep(.0,1.35,site.y);
		if (distance(site.xz,vec2(-7.35,-176.))<1.4) {
			float soot = smoothstep(4.85,5.65,site.y);
			albedo *= 1.-.22*(1.-smoothstep(.15,1.43,site.y + detail*.18));
			albedo *= 1.-.39*soot;
		} else if (n.z>.82) {
			albedo *= shelter(site);
		}
	} else if (surface<3.5) {
		vec2 slope = abs(n.x) > abs(n.z) ? site.zx : site.xz;
		vec3 clay = texture(stucco,slope*.58).rgb;
		float rows = smoothstep(.77,.98,fract(slope.y*4.3+.02*stain));
		float channels = .5+.5*cos(slope.x*27.32+.13*detail);
		float kiln = texture(weather,floor(slope*4.3)*.143).r-.5;
		float visible = 1.-smoothstep(.09,.22,max(fwidth(slope.x),fwidth(slope.y)));
		albedo *= (.64 + .49*clay) * (.92 + .29*(channels-.5-rows+.61*kiln)*visible + .41*(stain-.5) + .1*(detail-.5));
		gloss = .12;
	} else if (surface<4.5) {
		vec3 woodgrain = texture(wood, face*vec2(.67,.19)).rgb;
		albedo *= .56+woodgrain*.85;
		occlusion = .79+.21*smoothstep(-.42,.42,n.y);
	} else if (surface<5.5) {
		float sky = clamp((n.y+.28)*1.28,.0,1.);
		float reflection = texture(weather,site.xy*.067).r;
		float veil = smoothstep(.28,.78,reflection);
		sky = clamp(sky + .33*(veil-.44),0.,1.);
		albedo *= .42+.57*sky+.22*stain;
		emissive = mix(vec3(.035,.089,.118),vec3(.46,.53,.58),sky)*.51;
		if (diffuse.r>.7) {emissive=diffuse*(.56+.43*detail);}
		gloss = .74;
	} else if (surface<6.5) {
		vec3 enamel = texture(stucco,face*.9).rgb;
		albedo *= (.69+.41*enamel)*(.69+.54*detail);
		gloss = .56;
	} else if (surface<7.5) {
		albedo = diffuse*.22;
		float lens = .38 + .43*pow(max(dot(n,eye),.0),2.)+.21*detail;
		emissive = diffuse * lens + vec3(.12,.135,.15)*lens;
		gloss = .33;
	} else {
		vec3 blocks = texture(bedrock,face*.58).rgb;
		albedo *= .28 + blocks*1.51;
		occlusion = .57+.44*smoothstep(-.92,.34,site.y+stain*.29);
		gloss = .14;
	}
	if (!canopy && surface > 1.5 && surface < 2.5 && distance(site.xz,vec2(-7.35,-176.)) < 1.4 && abs(n.y)<.35) {
		n = normalize(vec3(site.x+7.35,.092,site.z+176.));
	}
	float irradiance = smoothstep(-.21,.92,dot(n,sun));
	if (!canopy && surface > 1.5 && surface < 4.5) {
		float rim = smoothstep(.10,.92,dot(n,normalize(vec3(.71,.23,.76))));
		emissive += albedo*vec3(.43,.32,.22)*rim;
	}
	vec3 ambient = vec3(.553,.692,.858)*(.72+.29*max(n.y,.0));
	vec3 direct = vec3(.901,.645,.391)*irradiance;
	vec3 color = albedo*(ambient+direct)*occlusion + emissive;
	float shine = pow(max(.0,dot(normalize(sun+eye),n)),18.);
	color += vec3(.904,.75,.521)*gloss*shine;
	// The sunny rim and the indigo foot of each island fade into the same coastal haze.
	float mist = 1.-exp(-max(.0,distance_m-88.)*.00348);
	float close_to_water = 1.-smoothstep(.24,6.2,height);
	vec3 air = mix(vec3(.418,.579,.696),vec3(.892,.734,.728),smoothstep(102.,498.,distance_m));
	float horizon = smoothstep(180.,480.,distance_m);
	float band = close_to_water*smoothstep(141.,308.,distance_m);
	float back = smoothstep(191.,481.,distance_m);
	color = mix(color,vec3(.217,.351,.491)+.183*coarse,back*.63);
	color = mix(color,air,clamp(.086+.874*mist+.182*band,.0,.928));
	color += vec3(.037,.036,.032)*horizon*(.58+.42*stain);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(max(color,vec3(.0)),vec3(2.2));
}
