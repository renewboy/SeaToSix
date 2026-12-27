shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D plank : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec2 extent;
uniform float clock;
uniform vec2 hoop;
uniform vec2 centre;
uniform vec2 sheet;
varying vec2 p;

void vertex() {
	p = (UV-.5)*extent+vec2(800.,450.);
}
float seam(vec2 q,vec2 a) {
	vec2 s = abs(q)-a;
	return length(max(s,vec2(0.)))+min(max(s.x,s.y),0.);
}
void fragment() {
	float slat = p.y+.068*p.x;
	float board = floor(slat/162.);
	float cut = abs(mod(slat,162.)-81.);
	float join = (.085*exp(-.8*abs(cut-79.))-.63*exp(-2.*abs(cut-81.)));
	vec2 s = p*vec2(.00089,.0017)+vec2(.216*board,.27*board);
	s.y += .062*s.x;
	float stain = texture(plank,s).r;
	vec2 worn = texture(grain,s).rg-.5;
	float ridges = dot(worn,vec2(.77,.24))*.41;
	vec3 wood = mix(vec3(.046,.177,.208),vec3(.092,.255,.262),.5+.43*cos(7.9*board));
	wood *= clamp(.792+.65*stain+ridges+join,.24,1.66);
	vec2 q = p-hoop-vec2(9.,15.);
	float d = length(q);
	float ring = .61*(1.-smoothstep(141.,177.,d));
	float contact = .48*(1.-smoothstep(133.,151.,length(p-hoop)));
	float edge = seam(p-centre-vec2(11.,16.),sheet*.5);
	float dark = .65*(1.-smoothstep(-6.,31.,edge));
	dark += .19*(1.-smoothstep(-3.,11.,seam(p-centre-vec2(4.,7.),sheet*.5)));
	float light = .57+.31*exp(-.000003*dot(p-vec2(104.,30.),p-vec2(104.,30.)));
	float pane = p.x-.54*p.y+13.*sin(clock*.21);
	float sun = .56*smoothstep(-309.,231.,pane)*(1.-smoothstep(454.,1074.,pane));
	sun *= 1.-.83*exp(-pow((pane-212.)*.021,2.));
	wood *= vec3(.93,1.,1.046)*light+sun*vec3(.83,.66,.45);
	vec2 point = (p-vec2(800.,450.))*vec2(.00092,.00142);
	wood *= 1.-.31*min(1.,dot(point,point));
	ALBEDO = wood*(1.-dark)*(1.-ring)*(1.-contact);
}
