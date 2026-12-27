shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D jersey : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 yoke;
uniform vec3 pose; // hand scale, squeeze, childhood blend
uniform int digit;
uniform vec4 lower_arm;
uniform bool nail;
uniform bool phone_hold = false;
uniform mat4 handset;
uniform vec2 pickup;
uniform vec3 pad_axis = vec3(-.665,.67,-.331);
varying vec3 local;
varying float contact;

// Surface groups are assigned by grip.gd. The pad contact was measured on
// the reduced game mesh with both distal joints closed around the hem.
const int INDEX = 1;
const int MIDDLE = 2;
const int RING = 3;
const int LITTLE = 4;
const int THUMB = 5;
const int WEB = 6;
const vec3 PINCH = vec3(-.4081,.0635,.0823);

vec2 hinge(vec2 p, vec2 joint, float angle) {
	vec2 q = p-joint;
	return joint + cos(angle)*q + sin(angle)*vec2(-q.y,q.x);
}

vec3 hand(vec3 v) {
	vec3 p = v;
	// Close the extra row of phalanges in the source scan into the web
	// between the middle and ring fingers and round the metacarpal arch.
	if (digit == WEB) {
		float root = max(-.273-v.x,0.);
		float web = smoothstep(.0,.047,root);
		p.x += root*(1.-.008/(root+.008));
		p.yz = mix(v.yz,vec2(.257,-.012),.974*web);
	}
	// A smooth, monotone lateral compression keeps the dorsal skin facing out.
	vec2 sides = p.zz + vec2(.054,-.027);
	vec2 edge = sqrt(sides*sides+vec2(.000082));
	float palm = 1.-smoothstep(-.237,.087,p.x);
	p.z -= .426*(edge.x-edge.y)*palm;
	p.y -= .027*palm*smoothstep(.185,.359,p.y)*(1.-smoothstep(.004,.128,abs(p.z)));
	float ridge = (1.-smoothstep(.001,.048,abs(p.z+.014)))*(1.-smoothstep(-.277,-.152,p.x));
	p.y -= .043*ridge*smoothstep(.233,.317,p.y);
	p.x += .023*ridge*(digit == WEB ? 1. : smoothstep(-.341,-.289,v.x));
	float hold = clamp((pose.y-.78)*5.,0.,1.);
	if (v.x < -.165) {
		float finger = 1.-smoothstep(-.299,-.165,v.x);
		// Patches share weights up to the fork at x = -.285. Distal to
		// the fork the nail and finger pad rotate together as one unit.
		float separate = 1.-smoothstep(-.331,-.285,v.x);
		float thumb = (1.-smoothstep(.116,.161,v.y))*smoothstep(.02,.071,v.z);
		thumb = mix(thumb,float(digit == THUMB),separate);
		float index = mix(smoothstep(.065,.129,v.z),float(digit == INDEX),separate);
		if (digit == THUMB) {
			p.xy = hinge(p.xy,vec2(-.308,.044),-.102*(1.-smoothstep(-.347,-.27,v.x)));
		}
		if (digit == INDEX) {
			p.xy = hinge(p.xy,vec2(-.412,.151),.1*(1.-smoothstep(-.04,.04,v.x+.412+v.y-.151)));
			p.xy = hinge(p.xy,vec2(-.344,.222),.070*(1.-smoothstep(-.382,-.306,v.x)));
		}
		if (digit >= MIDDLE && digit <= LITTLE) {
			vec2 joint = digit == MIDDLE ? vec2(-.36,.256) :
				(digit == RING ? vec2(-.351,.251) : vec2(-.327,.215));
			float curl = (digit == MIDDLE ? .34 : (digit == RING ? .508 : .58))+.065*hold;
			float distal = 1.-smoothstep(-.082,.061,dot(v.xy-joint,vec2(1.,.40)));
			p.xy = hinge(p.xy,joint,curl*distal*separate);
			p.z -= (digit == MIDDLE ? .016 : .012)*smoothstep(.285,.353,-v.x);
		}
		float curl = mix(.215+.065*hold,.034+.0018*hold,index);
		vec2 knuckle = mix(vec2(-.216,.245),vec2(-.203,.072),thumb);
		p.xy = hinge(p.xy,knuckle,mix(curl,-.047,thumb)*finger);
	}
	return p;
}

// For the phone, the four fingers carry the back while the thumb can
// reach the screen. Work in the handset frame so the pads stay in contact
// when the wrist turns to bring the speaker to the ear.
vec3 cradle(vec3 p, vec3 v) {
	vec3 q = (handset*vec4(p,1.)).xyz;
	float thumb = (1.-smoothstep(.116,.161,v.y))*smoothstep(.02,.071,v.z);
	thumb = mix(thumb,float(digit == THUMB),1.-smoothstep(-.331,-.285,v.x));
	float reach = (1.-smoothstep(-.347,-.208,v.x))*thumb;
	q.xy = hinge(q.xy,vec2(.053,-.086),.418*pickup.x*reach);
	q.y += .011*pickup.y*reach;
	q.z += (.0054-.006*pickup.x)*reach;
	float support = (1.-smoothstep(.0396,.053,q.x))*(1.-smoothstep(.0791,.087,-q.y));
	// Round the contact instead of leaving a hard crease where the pad flattens.
	float side = thumb>.5 ? 1. : -1.;
	float z = q.z*side-.00555;
	float offset = .5*(sqrt(z*z+.000002)-z);
	q.z += side*support*offset;
	return transpose(mat3(handset))*(q-handset[3].xyz);
}

// Rest-space cross-sections from Pinch. The narrowest wrist ring lies at
// x=.078. Map the proximal rings onto the forearm and the turn at the elbow.
vec3 forearm(vec3 v, float youth, vec3 wrist) {
	float t = (v.x-.078)/.186;
	float b = clamp(t,0.,1.);
	float length_m = lower_arm.w;
	vec3 lower = lower_arm.xyz;
	vec3 upper = normalize(vec3(.77,-.58,.29));
	float turn = clamp((t-.83)/.344,0.,1.);
	float wrist_turn = clamp(t/.22,0.,1.);
	vec3 axis = mix(vec3(1.,0.,0.),lower,wrist_turn);
	axis = normalize(mix(axis,upper,turn));
	vec3 y = normalize(cross(vec3(0.,0.,1.),axis));
	vec3 z = cross(axis,y);
	float before = min(t,.22)*(1.-.5*wrist_turn);
	float after = max(0.,t-.83)-min(max(0.,t-.83),.344)*(1.-.5*turn);
	vec3 centre = wrist+length_m*(lower*t+(vec3(1.,0.,0.)-lower)*before+(upper-lower)*after);
	// The extensor belly is fuller on the thumb side. Both epicondyles
	// are exposed again as the muscle narrows towards the elbow.
	float belly = exp(-11.*(b-.639)*(b-.639))*smoothstep(.0,.36,b);
	float triceps = smoothstep(1.,1.34,t);
	float rim = exp(-104.*(t-1.)*(t-1.));
	float squeeze = clamp((pose.y-.78)*5.,0.,1.);
	vec2 radius = vec2(.0264,.0321)+vec2(.0082,.0067)*smoothstep(.0,.81,b);
	radius += vec2(.0075,.007)*belly*(1.+.09*squeeze);
	radius += vec2(.001,.0034)*rim + vec2(.0094,.006)*triceps;
	radius *= mix(vec2(1.),vec2(.832,.841),youth);
	vec2 scan = vec2(.145+.0035*t,-.0182-.014*t);
	vec2 scan_radius = vec2(.0795,.097)+vec2(.039,.032)*smoothstep(.36,2.03,t);
	vec2 q = (v.yz-scan)/scan_radius;
	float twist = .26*smoothstep(.0,1.,t);
	q = cos(twist)*q+sin(twist)*vec2(-q.y,q.x);
	q *= radius*(1.+.072*belly*q.y);
	q += vec2(.0034,.0027)*belly;
	if (v.x>.295) {
		// The cuff encircles the upper arm. Fold over its hem, then let
		// the cotton gather in the crook, opening out at the shoulder.
		float cloth = smoothstep(.296,.306,v.x);
		float sleeve = smoothstep(.304,.458,v.x);
		float seam = 1.-smoothstep(.003,.009,abs(v.x-.312));
		float angle = atan(q.y,q.x+.0001);
		float fold = sin(8.*angle+4.5*sleeve)+.45*cos(13.*angle-6.*sleeve);
		q *= 1.+cloth*(.19+.054*seam+.036*fold)+sleeve*(.22+.076*fold);
		centre += yoke*smoothstep(.324,.447,v.x);
	}
	return centre + y*q.x + z*q.y;
}

vec3 pinch(vec3 p) {
	// Opposing pad normals fitted to the first three millimetres of skin.
	// The same local rotation acts on both pads, about the fixed contact.
	float r = length(p);
	if (r>=.028) return p;
	vec3 start = normalize(vec3(-.665,.67,-.331));
	vec3 end = normalize(mix(start,pad_axis,1.-smoothstep(.007,.028,r)));
	vec3 k = cross(start,end);
	vec3 q = cross(k,p);
	p += q+cross(k,q)/(1.+dot(start,end));
	// Soft tissue makes contact over the pad, not at just one vertex.
	// The opposing surfaces retain a thin wedge for the double hem.
	float pressure = smoothstep(.75,.99,pose.y);
	float touch = 1.-smoothstep(.0038+.001*pressure,.0103,r);
	float side = digit==INDEX ? 1. : -1.;
	float depth = dot(p,end);
	p += (side*mix(.00015,.000085,pressure)-depth)*touch*end;
	return p;
}

vec3 bend(vec3 v) {
	vec3 p = v.x<.087 ? hand(v) : v;
	if (phone_hold) {
		float arm = max(0.,p.x-.078);
		p.x += 1.025*arm*smoothstep(.0,.13,arm);
		p.z += arm*.079;
		return cradle((p-PINCH)*pose.x,v);
	}
	vec3 scale_m = vec3(1.-.096*pose.z,1.+.021*pose.z,1.+.059*pose.z)*pose.x;
	p = (p-PINCH)*scale_m;
	if (v.x>.012) {
		vec3 wrist = (vec3(.078,.145,-.0182)-PINCH)*scale_m;
		vec3 arm = forearm(v,pose.z,wrist);
		float blend = smoothstep(.012,.144,v.x);
		p = mix(p,arm,blend);
		// Integrate the change in axial spacing through the wrist. The
		// tangent stays continuous on both sides of the narrowest ring.
		float dx = v.x-.078;
		float waist = clamp(dx+.066,.0,.132);
		float spacing = waist*waist/.264 + max(.0,dx-.066);
		p.x += (spacing-dx*blend)*(lower_arm.w/.186-scale_m.x);
	}
	if (digit==INDEX || digit==THUMB) p = pinch(p);
	return p;
}

void vertex() {
	local = VERTEX;
	vec3 tangent = normalize(cross(NORMAL,abs(NORMAL.y)>.85?vec3(1.,0.,0.):vec3(0.,1.,0.)));
	vec3 bitangent = cross(NORMAL,tangent);
	vec3 p = bend(local);
	vec3 u = bend(local+.0005*tangent)-p;
	vec3 v = bend(local+.0005*bitangent)-p;
	NORMAL = normalize(cross(u,v));
	VERTEX = p;
	contact = 1.-smoothstep(.002,.018,length(p));
}

void fragment() {
	vec3 skin = texture(pigment,UV).rgb;
	skin = mix(vec3(.84,.574,.421),skin,smoothstep(.19,.49,skin.r));
	if (dot(NORMAL,VIEW)<.0) NORMAL = -NORMAL;
	vec2 coord = vec2(local.x+.39*local.y,local.z+.81*local.y);
	float grain = texture(pores,coord*1.55).r-.48;
	float mottling = texture(pores,coord*.31).r-.48;
	float adult = 1.-.79*pose.z;
	float joint = local.x+.343+.012*sin(15.*local.z+.54)+.002*grain;
	if (digit == THUMB) joint = local.x+.304+.010*(local.z-.11);
	float flex = (1.-smoothstep(.003,.044,abs(joint)))*smoothstep(.097,.169,local.y+local.z*.51);
	float crease = (1.-smoothstep(.0003,.0021,abs(joint-.006)));
	crease += .67*(1.-smoothstep(.0003,.0017,abs(joint+.003)));
	float pads = 1.-smoothstep(-.398,-.292,local.x);
	float knuckles = smoothstep(.19,.304,local.y)*(1.-smoothstep(.018,.083,abs(local.x+.184)));
	skin *= vec3(1.035,1.045,1.066);
	skin *= 1.+adult*(grain*.23+mottling*.108-crease*flex*.086);
	skin *= 1.+vec3(.058,-.057,-.036)*(flex*.87+knuckles+pads*.61);
	skin = mix(skin,vec3(.97,.52,.428),contact*.27);
	if (nail) {
		float tip = digit == THUMB ? -local.x-.410 : -local.y + (digit == INDEX ? .079 : (digit == MIDDLE ? .127 : .159));
		vec3 enamel = mix(vec3(.943,.59,.55),vec3(.993,.788,.689),smoothstep(-.001,.005,tip));
		skin = mix(skin,enamel,.53);
	}
	float rim = pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),3.);
	ALBEDO = skin*(.535-.088*contact);
	ROUGHNESS = nail ? .405 : .658+.06*grain;
	SPECULAR = nail ? .34 : .151;
	EMISSION = skin*vec3(.646,.613,.599)+rim*vec3(.076,.046,.031);
	if (local.x>.294 && !phone_hold) {
		float seam = smoothstep(.295,.302,local.x);
		vec2 hem = vec2(local.x-.302,local.z+.34*local.y);
		float weave = texture(jersey,hem*vec2(2.6,1.8)).r;
		vec3 cotton = mix(vec3(.20,.47,.498),vec3(.896,.775,.561),pose.z);
		float stripes = 1.-smoothstep(.002,.003,abs(local.x-.316));
		stripes += 1.-smoothstep(.0009,.0018,abs(local.x-.323));
		cotton = mix(cotton,vec3(.078,.294,.321),stripes);
		float stitch = (1.-smoothstep(.0005,.0013,abs(local.x-.31)))*step(0.,sin(1210.*hem.y));
		cotton *= .71+.54*weave+.16*stitch;
		float occlusion = 1.-.22*exp(-pow((local.x-.298)*167.,2.));
		ALBEDO = mix(ALBEDO,cotton*.72,seam)*occlusion;
		EMISSION = mix(EMISSION,cotton*.346,seam)*occlusion;
		ROUGHNESS = .84;
	}
}
