shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec4 trains[8];
uniform float clock;
uniform float wind;
uniform vec4 keel;
uniform float waterline;
uniform vec3 trail[5];
uniform vec4 ledges[6];

varying vec3 world;
varying flat vec3 local_eye;
varying vec2 slope;
varying float compression;

float wash(float x) { return exp(-x*x); }
float bell(vec2 p) { return exp(-dot(p,p)); }

void vertex() {
	// A perspective grid concentrates samples in the surf and around the sloop.
	float v = .5 - VERTEX.z;
	float d = 67.5 + 48. * v / (1. - .941*v);
	float u = VERTEX.x;
	vec2 p = vec2(u*d*(.385 + 6.2*u*u),-d);
	float swell = 0.;
	vec2 steep = vec2(0.);
	vec2 orbit = vec2(0.);
	float drag = 0.;
	for (int j = 0; j < 8; j++) {
		vec4 w = trains[j];
		float phase = dot(p,w.xy) - clock*w.z;
		// Remove spectral energy that would alias on the coarser horizon rings.
		float sample_span = max(0.,d-110.)*.022;
		float a = w.w * (.83 + .59*wind) * (1.-smoothstep(.43,2.74,length(w.xy)*sample_span));
		float s = sin(phase);
		float c = cos(phase);
		swell += a * (s + .106 * (2.*s*s - 1.));
		steep += w.xy * (a*c*(1. + .424*s));
		orbit += .47 * a * c * normalize(w.xy);
		drag += a * length(w.xy) * s;
	}
	world = vec3(p.x+orbit.x, -1.+swell, p.y+orbit.y);
	// Wave, boat and lighthouse coordinates are local to the shared bay.
	local_eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	VERTEX = world;
	slope = steep * (1. + .67*drag);
	compression = drag;
}

// Paint the two banks of the wake along the path the hull has actually travelled.
// Return the distance aft and the lateral distance from the wake's centre.
vec2 distance_to_wake(vec2 p) {
	float d2 = 500.;
	float aft = 0.;
	for(int i=0; i<4; i++) {
		vec2 axis = trail[i+1].xy-trail[i].xy;
		vec2 r = p-trail[i].xy;
		float t = clamp(dot(r,axis)/max(.01,dot(axis,axis)),0.,1.);
		r -= axis*t;
		float d = dot(r,r);
		if (d < d2) {
			d2 = d;
			aft = mix(trail[i].z,trail[i+1].z,t);
		}
	}
	return vec2(aft,sqrt(d2));
}

// A reflection ray intersects a section facing the camera at the mast.
// The projected sail narrows as the boat turns. Its red stripe follows the waves.
vec3 reflected_sail(vec3 water, vec3 normal, vec3 eye, vec3 point, vec2 camera, float ripple) {
	vec2 reach = keel.xy-camera;
	vec2 aim = normalize(reach);
	vec3 ray = reflect(-eye, normalize(mix(vec3(0.,1.,0.),normal,.38)));
	vec2 delta = point.xz-keel.xy;
	float distance_m = -dot(delta,aim) / max(.21,dot(ray.xz,aim));
	vec2 xaxis = vec2(-aim.y,aim.x);
	float x = dot(delta + ray.xz * distance_m,xaxis) + ripple*.51;
	float y = point.y - waterline + distance_m * ray.y;
	float span = abs(dot(xaxis,keel.zw));
	float shadow = bell(vec2(x/(.85+1.37*span),y/.55));
	water = mix(water,vec3(.071,.221,.337),shadow*.79);
	float fade = smoothstep(-.16,.21,y) * (1. - smoothstep(1.05,1.36,y));
	float hull = (1.-smoothstep(.81,1.19,abs(x)/(.66+1.65*span))) * fade;
	vec3 body = mix(vec3(.641,.241,.167),vec3(.842,.741,.581),smoothstep(.27,.57,y));
	water = mix(water,body,hull*.54);
	float width = max(.03, (.28+1.89*span) * (1.-(y-1.1)*.264));
	float canvas = (1.-smoothstep(.71,1.13,abs(x)/width)) * smoothstep(.65,1.18,y);
	vec3 sail = mix(vec3(1.,.885,.718),vec3(.79,.358,.212),wash((y-1.74)*4.5));
	return mix(water,sail,canvas * (.49+.36*ripple) * (1.-smoothstep(1.3,5.,y)));
}

void fragment() {
	vec2 p = world.xz;
	vec3 to_eye = local_eye - world;
	vec3 eye = normalize(to_eye);
	float d = to_eye.z;
	float distant = smoothstep(44.,262.,d);
	float horizon = smoothstep(106.,594.,d);
	float atmosphere = smoothstep(42.,169.,d);
	float swell = world.y + 1.;
	// Each octave is a different cut of a directional wind-wave spectrum.
	// Its gradients are resolved in world space before the sky is reflected.
	vec2 drift = vec2(-.11,.31)*clock;
	float basin = texture(field,p*.0027 + vec2(.00024,-.00048)*clock).r-.5;
	float shade = texture(field,(p-drift)*vec2(.0016,.00114)).r;
	float cloud_shadow = smoothstep(.46,.77,shade+basin*.22);
	mat2 turn = mat2(vec2(.935,.355),vec2(-.355,.935));
	mat2 cross_sea = mat2(vec2(.871,-.491),vec2(.491,.871));
	vec2 q = p + .36*slope.yx;
	vec4 long_wave = texture(ripples,turn*q/17.2 - vec2(.003,.096)*clock)-.5;
	vec4 ruffle = texture(ripples,cross_sea*q/8.74 - vec2(.001,.11)*clock + .017*long_wave.rg)-.5;
	vec4 capillary = texture(ripples,q/3.1 - vec2(.012,.18)*clock + .024*ruffle.rg)-.5;
	float swell_noise = texture(field,(p-drift)*vec2(.011,.022)+basin*.019).r-.5;
	float facets = long_wave.b;
	float chop = ruffle.b;
	float spray = capillary.a;
	float brush = texture(field,q * vec2(.086,.28) + vec2(.013,-.084)*clock).r-.5;
	vec2 decode = vec2(.294,.556);
	vec2 small = (long_wave.rg * decode) * turn + (ruffle.rg * decode) * cross_sea * .67;
	small += capillary.rg * decode * .35;
	float fetch = .79 + .27*wind + .34*swell_noise;
	vec2 gradient = slope + fetch * small;
	vec3 n = normalize(vec3(-gradient.x,1.,-gradient.y));
	float tip = compression + .36*long_wave.a + .18*ruffle.a;
	// Absorption in deep cobalt water, and light scattered back from the shelf.
	float shelf = 1.-smoothstep(68.,107.,-p.y+basin*11.+swell_noise*2.);
	float upwelling = .46 + .51*basin + .25*swell_noise + .19*facets + .38*tip;
	upwelling += .28*swell - .83*n.z - .184*cloud_shadow;
	vec3 deep = mix(vec3(.043,.243,.345),vec3(.047,.218,.393),distant);
	vec3 blue = mix(vec3(.101,.469,.616),vec3(.143,.421,.661),distant);
	vec3 water = mix(deep,blue,smoothstep(.015,.691,upwelling));
	float jade = smoothstep(-.27,.48,tip+.29*swell_noise + .18*facets + .23*swell);
	vec3 sea_glass = mix(vec3(.036,.381,.419),vec3(.258,.658,.594),jade);
	water = mix(water,sea_glass,shelf*(.38+.36*jade));
	water += vec3(.026,.121,.109)*smoothstep(.12,.41,tip + swell*.21);
	water *= 1.-.11*cloud_shadow;
	// Near-horizontal facets return the pale horizon. Steeper slopes catch
	// blue sky, shaded water, or reflected peach cumulus.
	vec3 reflection = reflect(-eye,n);
	float grazing = .064 + .56*pow(1.-clamp(dot(n,eye),0.,1.),4.1);
	float h = reflection.y;
	vec3 sky = mix(vec3(.683,.783,.834),vec3(.238,.517,.83),smoothstep(.004,.61,h));
	vec2 sky_ray = reflection.xz / max(.081,h);
	float vapour = texture(field,sky_ray*vec2(.11,.18)+clock*.0004).r;
	float cloud = smoothstep(.46,.78,vapour) * wash((h-.169)*5.1);
	sky = mix(sky,vec3(.997,.794,.698),cloud*.84);
	sky = mix(vec3(.067,.235,.373),sky,smoothstep(-.064,.136,h));
	sky = mix(sky,vec3(.412,.629,.802),.77*atmosphere);
	water = mix(water,sky,grazing);
	float horizon_light = wash((h-.115)*12.6);
	water += vec3(.089,.127,.163) * horizon_light * (.44+.55*jade) * (1.-.63*atmosphere);
	// A narrow, cool secondary reflection at the lip of each wave.
	float crest = smoothstep(.046,.219,tip) * wash((h-.277)*11.);
	water += vec3(.22,.30,.289)*crest*(1.-atmosphere);
	water += vec3(.052,.112,.13)*smoothstep(.16,.31,tip);
	// Small facets scattered over a wind-roughened surface catch the low sun.
	float far_swells = texture(field,p*vec2(.017,.006)-clock*vec2(-.001,.008)).r-.5;
	water = mix(water,vec3(.254,.497,.706),atmosphere*.394);
	water += vec3(.139,.18,.189)*far_swells*atmosphere;
	vec3 sun = normalize(vec3(.051,.126,-1.));
	vec3 half_way = normalize(sun+eye);
	vec2 offset = n.xz - half_way.xz;
	float reflected_sun = bell(offset*vec2(4.6,6.1));
	float glitter = bell(offset*mix(vec2(15.3,23.1),vec2(11.5,17.1),atmosphere));
	float glint = bell(offset*vec2(31.4,45.3));
	float stray = smoothstep(.146,.361,tip+.23*chop) * smoothstep(.014,.271,facets*.91+.72*spray);
	float spark = glitter*(.79 + .41*brush)+ .73*glint + stray*.47;
	spark *= 1.-.54*atmosphere;
	float lobe = reflected_sun * (.126+.127*facets);
	water = mix(water,vec3(.943,.81,.717),lobe);
	water = mix(water,vec3(1.,.863,.684),smoothstep(.095,.56,spark));
	water = mix(water,vec3(1.,.986,.869),smoothstep(.51,.88,spark));
	float lather = smoothstep(-.122,.236,spray+.53*chop+.64*brush);
	float curl = tip + .079*chop + .106*facets;
	float foam = smoothstep(.237,.358,curl) * (.27+.67*lather) * (1.-distant);
	// Swash climbs the granite shelf. Bright lines separate from the stones
	// on the backwash and break into small islands of aerated water.
	if (p.y > -89.) {
		float sand = -p.y-68.9;
		for (int i = 0; i < 6; i++) {
			vec4 rock = ledges[i];
			float edge = (length((p-rock.xy)/rock.zw)-1.)*min(rock.z,rock.w);
			sand = min(sand,edge);
		}
		float sea = sand + .93*swell + .24*facets + .185*chop;
		water = mix(water,vec3(.045,.278,.33),(.55+.32*facets)*(1.-smoothstep(-.56,.44,sand)));
		float brine = (1.-smoothstep(-.29,.49,sea))*(.67+.41*lather);
		float lace = wash((sea-.126+.105*brush)*8.1) * lather;
		brine += .51*lace;
		float surge = .445 + .361*sin(1.6*clock + p.x*.46) + .23*swell_noise;
		float tongue = wash((sea-.34-surge*.8-.26*brush)*7.3)*smoothstep(-.04,.26,facets+chop);
		float spindrift = smoothstep(.66,.938,lather)*(1.-smoothstep(.36,1.71,sea));
		foam += brine + .74*tongue + .24*spindrift;
	}
	if (p.y < -131.) {
		float t = p.y+176.;
		float x = local_eye.x - to_eye.x*(176.+local_eye.z)/d;
		x += 1.32*facets + 2.44*chop + .66*spray;
		float wall = smoothstep(-.7,1.,t) * (1.-smoothstep(2.,23.,t)) * (1.-smoothstep(-6.5,-5.7,x));
		water = mix(water,vec3(.124,.282,.423),wall*(.57+.37*facets));
		float beacon = wash((x+7.35)*.73) * smoothstep(.011,.26,facets+.56*chop);
		water = mix(water,vec3(.879,.661,.547),wall*beacon*.86);
		float jetty = abs(p.y+173.1 + 1.52*swell + .94*facets);
		float lip = (1.-smoothstep(.17,2.28,jetty)) * (1.-smoothstep(-6.,-5.25,p.x));
		float shallows = abs(p.y+212.8 + .024*p.x + swell*2.1 + 1.9*facets);
		float outer = distance(vec2((p.x+47.)*.91,p.y+187.),vec2(0.));
		lip += wash((outer-18.5 + 2.68*facets + swell)/1.3) * smoothstep(-180.,-166.,p.y);
		foam += (lip+.7*wash(shallows*.35)*smoothstep(5.6,8.,p.x)) * (.21+.76*lather);
		water = mix(water,vec3(.156,.397,.618),smoothstep(173.,252.,-p.y) *
			smoothstep(.048,.155,abs(to_eye.x/d)) * (.34 + .38*facets));
	}
	vec2 delta = p - keel.xy;
	vec2 aft_side = vec2(-dot(delta,keel.zw),abs(dot(delta,vec2(-keel.w,keel.z))));
	float wake = 0.;
	if (dot(delta,delta) < 540.) {
		water = reflected_sail(water,n,eye,world,local_eye.xz,facets+spray*.68);
		vec2 trail_distance = distance_to_wake(p);
		float aft = trail_distance.x;
		float outboard = trail_distance.y;
		float edge = outboard-.227*aft-.56 + .38*chop + .225*spray;
		float rim = wash(edge*4.1) + .42*wash((edge+.4)*5.);
		float churn = (1.-smoothstep(.17,1.67,outboard))*smoothstep(.68,2.5,aft)*lather;
		float vanish = smoothstep(.16,1.38,aft) * (1.-smoothstep(4.,10.7,aft));
		wake = vanish * (rim*(.859+.75*facets)+.94*churn);
		float contact = bell(aft_side/vec2(2.29, .698));
		float bow = abs(aft_side.y-.54-.183*aft_side.x + .077*spray);
		wake += .86*wash(bow*8.7) * wash((aft_side.x+.84)*.68);
		water = mix(water,vec3(.067,.188,.244),.825*contact);
	}
	water = mix(water,vec3(.881,.958,.937),min(1.,foam));
	water = mix(water,vec3(.992,.975,.88),min(1.,wake));
	// Aerial perspective: airborne salt catches apricot light at the waterline.
	float spindrift_haze = 1.-exp(-max(d-73.,0.)*.0043);
	float horizontal = (p.x-local_eye.x)/d;
	float sun_glow = wash((horizontal-.055)*6.5);
	vec3 mist = mix(vec3(.636,.734,.797),vec3(.978,.835,.748),horizon);
	mist = mix(mist,vec3(1.,.896,.801),sun_glow*.52);
	water = mix(water,mist,spindrift_haze*(.56+.39*horizon));
	vec3 airglow = mix(vec3(.926,.809,.768),vec3(.997,.907,.799),sun_glow);
	water = mix(water,airglow,.94*smoothstep(405.,873.,d));
	water += vec3(.068,.038,.019)*sun_glow*smoothstep(32.,184.,d)*(1.-horizon);
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(max(vec3(0.),water),vec3(2.2));
}
