shader_type spatial;
render_mode cull_disabled;

uniform vec2 weather;
uniform sampler2D clay : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 room;
varying float kind;

void vertex() {
	room = VERTEX;
	kind = UV2.y;
	float t = weather.x;
	float phase = 1.79*t + room.z * 1.98 + room.x * 1.23;
	float gust = sin(phase + 1.26 * sin(t * 0.71 + 1.6 * room.y));
	float shake = cos(4.49*t - 4.0*room.x + 4.2*room.z);
	float sway = UV2.x * (0.44 + weather.y * 0.72);
	vec3 breeze = vec3(-0.78 + 0.71 * gust, 0.19 * shake, 0.42 * gust + 0.13 * shake);
	VERTEX += sway * breeze;
}

float grain(vec3 p) {
	p = fract(p * vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx + 33.33);
	return fract((p.x+p.y)*p.z);
}

float stroke(float d, float width, float a) {
	return 1.0-smoothstep(width-a,width+a,abs(d));
}

vec3 vessel(vec3 base, float form, vec2 at, float speckle, out float glaze) {
	float a = clamp(fwidth(at.y)*0.7,0.002,0.09);
	float y = at.y;
	float angle = TAU*at.x;
	float press = sin(y*75.0+0.66*sin(angle*2.0));
	float kiln = (texture(clay,vec2(at.x*2.,at.y*.47)).r-.488)*4.9;
	float nick = smoothstep(.39,.5,kiln);
	float rim = smoothstep(.937,1.05,y);
	float detail = 1.0-smoothstep(.009,.044,fwidth(at.x));
	vec3 cream = vec3(.977,.866,.662);
	vec3 cobalt = vec3(.108,.266,.379);
	vec3 oxide = vec3(.488,.212,.118);
	float stain = 0.52+0.22*press+0.18*sin(3.0*angle+1.71*y)+0.18*speckle;
	glaze = 0.42 + 0.28*rim + 0.19*press + 0.12*kiln;
	base *= 0.954+0.024*press+0.073*kiln+0.062*speckle;
	if (form < 0.5) {
		// White slip applied as a turning wave just below the lip.
		float wave = stroke(y-0.774-.047*sin(angle*10.0),.016,a);
		float edging = stroke(y-.674,.009,a)+stroke(y-.877,.012,a);
		base = mix(base,cream,0.69*min(1.0,wave*detail+edging));
		base *= .905+.11*stain-.07*nick;
		glaze *= .23;
	} else if (form < 1.5) {
		// An ash-glazed shallow bowl with a dark bare foot.
		float breakline = y+0.046*sin(7.0*angle)+0.073*stain;
		base = mix(oxide*.68,base,smoothstep(.495,.535,breakline));
		base = mix(base,vec3(.64,.77,.675),0.44*stain+0.24*rim);
		base -= .139*stroke(y-1.09,.029,a);
		glaze = .65+.24*rim;
	} else if (form < 2.5) {
		float trails = smoothstep(.49,.92,stain+0.094*sin(angle*19.0));
		base = mix(base,vec3(.322,.568,.564),.43*trails);
		base += .133*rim;
		base = mix(base,oxide*1.2,stroke(y-.113,.044,a));
		glaze = .70+.12*rim;
	} else if (form < 3.5) {
		// Hand-painted cobalt sprays, following the circumference of a white bowl.
		vec2 q = vec2(fract(7.0*at.x)-.5,y-.607);
		float stem = stroke(q.y-0.183*sin(q.x*TAU),.013,a);
		float leaves = 0.0;
		for (int i=0;i<4;i++) {
			float u = float(i)-1.5;
			vec2 t = q-vec2(u*.167,.176*sin(u*1.05)+.09*sign(u));
			t = mat2(vec2(.764,-.646),vec2(.646,.764))*t;
			leaves = max(leaves,1.0-smoothstep(.86-a*7.,1.0+a*7.,length(t/vec2(.048,.117))));
		}
		float edge = stroke(y-.278,.022,a)+stroke(y-.93,.021,a)+stroke(y-1.058,.017,a);
		float brush = min(1.,edge+detail*max(leaves,stem)*(.78+.26*stain));
		base = mix(base,cobalt,brush);
		glaze = .69+.14*rim;
	} else if (form < 4.5) {
		float flutes = 0.5+0.5*cos(angle*16.0);
		base *= .79+.22*flutes;
		base = mix(base,oxide,0.62*stroke(y-.936,.015,a));
		glaze = .33+.41*rim;
	} else {
		float drop = sin(angle*11.0+sin(angle*4.0))*.059;
		float dip = smoothstep(.813,.92,y+.20*stain+drop);
		base = mix(base,cream,dip*.77);
		base = mix(base,oxide,.59*stroke(y-1.02,.013,a));
		glaze = .71 + .1*dip;
	}
	return base * (.77+.23*smoothstep(.08,.41,y));
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec2 porous = room.xz + room.y * vec2(.39,.73);
	float grit = (texture(clay,porous*1.53).r-.488)*4.2;
	float highlight = 0.0;
	float glaze = 0.0;
	if (kind > 7.5) {
		base = vessel(base,kind-8.0,UV,grit,glaze);
		highlight = 0.051 + 0.099*glaze*pow(1.0-clamp(abs(dot(VIEW,NORMAL)),0.0,1.0),3.0);
	} else if (kind > 0.5) {
		float across = abs(UV.x-0.5)*2.0;
		float rib = 1.0 - smoothstep(0.005,0.068,across);
		float vein = smoothstep(.82,1.,cos((UV.y-.135*across)*36.0))*(1.-across);
		float rim = smoothstep(.72,1.,across);
		float sun = .50+.50*sin(9.0*room.z-11.3*room.y+2.6*cos(room.x*6.0));
		base *= 0.85+0.16*sun+0.16*UV.y+0.07*grit;
		highlight = .072+.12*sun;
		if (kind < 2.5) {
			float petal = step(1.5,kind);
			base += vec3(.15,.10,.036)*(rib+.33*vein+rim*.88)*(1.-petal*.63);
			highlight += .236*petal+rim*.093;
			base += vec3(.043,.034,.038)*petal;
		} else if (kind < 3.5) {
			float stripe = 1.0-smoothstep(.23,.32,across);
			base = mix(base,vec3(.914,.894,.641),.77*stripe+.18*rim);
			highlight += .074;
		} else if (kind < 4.5) {
			base = mix(base,vec3(.842,.433,.33),.68*smoothstep(.77,1.,UV.y)+.14*rim);
			base += vec3(.034,.049,.085)*smoothstep(.25,.81,UV.y);
		} else if (kind < 5.5) {
			float peel = grain(floor(room*802.0))-.50;
			float sunward = smoothstep(.03,.97,UV.y);
			highlight = .152 + .26*sunward;
			glaze = .74;
			base = COLOR.rgb*(.75+.29*sunward+.062*peel);
			base += vec3(.04,.10,.021)*sunward;
		} else {
			base += vec3(.123,.072,.024)*rib;
			highlight += .217+rim*.069;
		}
	} else {
		float lime = texture(clay,porous*.72).r-.488;
		base *= .986+.22*grit+.82*lime;
		base = mix(base,base*vec3(.73,.68,.62),smoothstep(.065,.203,lime)*.48);
	}
	ALBEDO = base;
	EMISSION = base*highlight;
	ROUGHNESS = .86-.45*glaze;
	SPECULAR = .066+.25*glaze;
}
