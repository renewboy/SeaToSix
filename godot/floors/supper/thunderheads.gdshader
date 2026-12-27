shader_type spatial;
render_mode unshaded,cull_back,blend_mix,fog_disabled,depth_draw_never;
uniform sampler3D noise_field : repeat_enable,filter_linear;
uniform float clock;
uniform float wash;
uniform vec3 origin;
uniform vec3 disk;
varying vec3 box;
varying vec3 ray;
varying flat vec3 toward;
varying flat vec3 proportions;
varying flat vec4 tint;

void vertex() {
	tint = INSTANCE_CUSTOM;
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	proportions = extent/extent.y;
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 distance_to_sun = origin+disk-MODEL_MATRIX[3].xyz;
	toward = normalize(vec3(distance_to_sun.xy,-.31))/proportions;
	ray = (world-CAMERA_POSITION_WORLD)/extent;
	box = VERTEX*2.;
}

float coverage(vec3 p, vec3 uv) {
	vec3 q = p;
	q.y += .14+.094*sin(p.x*7.46+tint.x*16.8)+.094*p.x;
	q.y *= mix(1.61,1.12,smoothstep(-.24,.13,q.y));
	q.xz *= vec2(1.13,1.44);
	float smooth_mass = textureLod(noise_field,uv,0.).r;
	float granules = textureLod(noise_field,uv*2.96+.002*clock,0.).r;
	float vapor = .84-dot(q,q)+1.35*(smooth_mass-.46)+.41*(granules-.55);
	return smoothstep(.05,.51,vapor)*(1.-smoothstep(.72,.98,max(max(abs(p.x),abs(p.y)),abs(p.z))));
}
void fragment() {
	vec3 direction = normalize(ray);
	vec3 reach = (1.-sign(direction)*box)/max(abs(direction),vec3(.00001));
	float length_step = min(min(reach.x,reach.y),reach.z)/11.;
	vec3 stride = direction*length_step;
	vec3 p = box+.5*stride;
	vec3 vel = vec3(5.7,3.1,6.7)*tint.x+clock*vec3(-.0039,-.001,.0006);
	vec3 scale = min(vec3(4.56),proportions)*.47;
	float total = .0;
	float lit = .0;
	float depth = .0;
	for(int i=0;i<11;i++){
		vec3 uv = scale*p+vel;
		float den = coverage(p,uv);
		if(den>.004){
			vec3 probe = p+toward*.31;
			float screen = coverage(probe,probe*scale+vel);
			float amount = (1.-total)*(1.-exp(-length_step*den*5.4));
			depth+=den*length_step;
			lit+=amount*clamp(.46+.36*den-.61*screen+.246*p.y+.1*p.x,.0,1.);
			total+=amount;
		}
		p+=stride;
		if(total>.986) break;
	}
	vec3 view = normalize(direction*proportions);
	float halo = exp(-length(view-normalize(origin+disk-CAMERA_POSITION_WORLD))*6.4);
	float thin = exp(-depth*3.);
	float density = lit/max(total,.001);
	float glow = smoothstep(.16,.711,density+thin*.27);
	vec3 base = mix(vec3(.386,.248,.382),vec3(.841,.322,.313),glow);
	base = mix(base,vec3(1.,.647,.346),smoothstep(.45,.715,density+.41*thin));
	base += vec3(.328,.238,.125)*halo;
	vec3 gold = vec3(1.,.87,.534);
	base = mix(base,gold,smoothstep(.41,.87,thin)*(.44+.53*halo));
	base = mix(base,vec3(1.,.678,.428),tint.z*.47);
	ALBEDO = base;
	ALPHA = total*wash*tint.y*(1.-.53*halo);
}
