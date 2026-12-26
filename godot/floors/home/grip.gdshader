shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 pose; // hand scale, squeeze, childhood blend
uniform int digit;
uniform bool nail;
uniform bool phone_hold = false;
uniform mat4 handset;
uniform vec2 pickup;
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

vec3 bend(vec3 v) {
	vec3 p = v;
	if (v.x < .087) p = hand(v);
	// Fixed wrist-to-elbow calibration, approximately 27 cm for an adult.
	float arm = max(0.,p.x-.078);
	p.x += 1.025*arm*smoothstep(.0,.13,arm);
	p.z += arm*.079;
	p = (p-PINCH)*pose.x;
	// Shorter phalanges and a rounder palm share the same pad origin.
	// Preserve the wrist length that carries the forearm out of the frame.
	if(!phone_hold && pose.z>0.) {
		float palm=1.-smoothstep(-.17,.103,v.x);
		p.x*=1.-.156*pose.z*palm;
		p.yz*=1.+pose.z*palm*vec2(.063,.13);
	}
	if (phone_hold) p = cradle(p,v);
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
}
