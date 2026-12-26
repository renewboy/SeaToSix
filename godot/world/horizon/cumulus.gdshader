shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float wind;
varying vec3 world;
varying vec3 n0;
varying float column;
varying float scale;

void vertex() {
	vec3 param = INSTANCE_CUSTOM.xyz;
	float t = clock * .027;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float big = textureLod(field, p.xy * .0068 + p.z * .0017 + .001 * clock, 0.).r - .5;
	float small = textureLod(field, p.xy * .0215 + p.z * .0047, 0.).r - .5;
	VERTEX.y *= .43 + .57*smoothstep(-1.,.0,VERTEX.y);
	VERTEX *= 1. + big * .43 + small * .36;
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world.x += 8. * sin(t + 6.28 * param.z) + 1.5 * wind * cos(t * 2. + param.z);
	world.y += .43 * sin(world.x * .13 + t * 1.63);
	column = (world.y - param.x) / param.y;
	scale = param.y;
	n0 = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.);
}

void fragment() {
	float altitude = normalize(world-CAMERA_POSITION_WORLD).y;
	vec2 g = world.xy - vec2(0.,.21)*world.z;
	vec2 uv = g / (scale * 2.8);
	float big = texture(field,uv * vec2(.72,1.) + vec2(.00092,0.)*clock).r - .5;
	float fine = texture(field,uv * vec2(1.76,3.58)).r - .5;
	float stroke = texture(field,world.xy * vec2(.07,.12)).r - .5;
	vec3 n = normalize(n0 + vec3(big * .42,stroke * .29,fine * .19));
	float key = dot(n, normalize(vec3(.68, .72, .14)));
	float x = column * .56 + .31 * key + big * .36 + fine * .277 + stroke * .088;
	float high = smoothstep(.04,.32,altitude);
	vec3 base = mix(vec3(.932,.642,.677), vec3(.564,.687,.914),high);
	vec3 middle = mix(vec3(1.,.759,.641), vec3(.967,.819,.812),high);
	vec3 rim = mix(vec3(1.,.926,.766),vec3(1.,.965,.886),high);
	vec3 air = mix(base, middle, smoothstep(-.04,.52,x));
	air = mix(air,rim,smoothstep(.422,.717,x));
	float silver = smoothstep(.41,.75,key)*smoothstep(.56,.86,column);
	air += vec3(.087,.049,.018) * silver;
	float frost = (1. - smoothstep(.01,.51,column + big*.21));
	air = mix(air, mix(vec3(1.,.768,.721),vec3(.511,.683,.923),high),frost*.43);
	air += fine * .065 + stroke * .046;
	ALBEDO = OUTPUT_IS_SRGB ? air : pow(air,vec3(2.2));
}
