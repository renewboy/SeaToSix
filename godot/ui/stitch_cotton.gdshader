shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;

uniform sampler2D linen : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stitches : source_color,repeat_disable,filter_linear;
uniform vec2 extent;
uniform vec2 touch = vec2(-1.);
uniform vec2 finger = vec2(-1.);
uniform float clock;
uniform float tug;
uniform float drift;
uniform float turn;
uniform float elapsed;
uniform bool framed;
uniform float stitched = 1.;

varying vec3 object_position;

// A stretched, pinned sheet. Zero displacement at each of the four
// anchor points, increasing travel towards the centres of the free hems.
vec3 surface(vec2 uv) {
	vec2 p = (uv-.5)*extent;
	vec2 edge = min(uv,1.-uv);
	float arc = sin(PI*uv.x)*sin(PI*uv.y);
	float loose = smoothstep(.007,.14,length(edge-vec2(.029,.047)));
	float x = uv.x;
	float y = uv.y;
	float t = clock;
	float broad = 7.1*sin(15.*x+4.7*y+1.25*sin(4.*y+t*.42)+t*.53);
	float curl = 4.8*sin(25.*x-4.5*y-t*.44)*(.25+.75*y);
	float creases = 1.55*sin(39.*x+10.*y+.8*sin(y*8.+t*.39)+.9*t);
	float side = 4.3*cos(19.*y+2.15*x+t*.79)+3.2*sin(31.*y-4.*x-t*.71);
	float tension = exp(-4.1*edge.x)+exp(-5.7*edge.y);
	vec2 pin = max(edge,vec2(0.))+.002;
	float corner = 3.2*cos(29.*atan(pin.y,pin.x))*exp(-11.*length(edge));
	float d = length((uv-touch)*extent);
	float ripple = -12.*tug*exp(-d*.013)*cos(.047*d-elapsed*10.);
	float front = (d-320.*elapsed)*.028;
	ripple += 6.5*exp(-front*front)*tug;
	// The crest of a turn carries the page horizontally. Ease it out at
	// the top seam and at either end of the turnover.
	float sweep = x-1.34*turn+.17;
	float rolling = sin(PI*turn)*exp(-27.*sweep*sweep);
	float lift = 55.*rolling*(.43+.57*y);
	float near_hand = exp(-.00017*dot((uv-finger)*extent,(uv-finger)*extent))*drift;
	float z = 14.+loose*(broad+curl+creases+side*tension*.65+corner+lift+ripple-4.*near_hand);
	z = max(z,2.5);
	p.x += loose*(2.9*cos(y*6.4+x*3.+t*.51)+2.2*sin(13.*y+t*.3)+15.*rolling);
	p.y += loose*(3.4*sin(14.*x-y*4.+t*.6)-2.5*cos(22.*x-3.*y+t*.37)+2.3*sin(x*5.+t*.63));
	return vec3(p.x,-p.y,z)*.001;
}

void vertex(){
	vec3 p = vec3((UV.x-.5)*extent.x,(.5-UV.y)*extent.y,7.);
	if(framed) {
		float d = length(UV-.5);
		p.z += (1.-smoothstep(.24,.50,d))*(1.8*cos(13.*UV.y+clock*.69+6.*UV.x)-tug*5.);
		VERTEX = p*.001;
	} else {
		// Extend only the outer row past the hem. The true boundary is
		// UV 0..1, so even its outside half-pixels can receive coverage.
		UV += (step(vec2(.999),UV)-step(UV,vec2(.001)))*2.5/extent;
		VERTEX = surface(UV);
		vec2 step_uv = 1./extent;
		vec3 across = surface(UV+vec2(step_uv.x,0.))-VERTEX;
		vec3 down = surface(UV+vec2(0.,step_uv.y))-VERTEX;
		NORMAL = normalize(cross(down,across));
	}
	object_position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 p = (UV-.5)*extent;
	vec2 uv = p*.00267;
	float fiber = texture(linen,uv).r;
	vec2 nap = texture(grain,uv).xy-.5;
	vec2 thread = vec2(p.x+.16*p.y,p.y-.12*p.x);
	vec2 wave = sin(thread*2.23);
	vec2 thread_width = fwidth(thread);
	float woven = (wave.x*.037+wave.y*.043+wave.x*wave.y*.039)*(1.-smoothstep(1.,1.8,max(thread_width.x,thread_width.y)));
	vec3 n = normalize(NORMAL+vec3(nap*.154,0.));
	vec3 light = normalize(vec3(-.61,.54,.97));
	float direct = dot(n,light);
	float softness = clamp(.52+.59*direct,.31,1.2);
	vec3 cloth = (framed ? vec3(.994,.898,.702) : vec3(.994,.931,.781));
	cloth *= clamp(1.+.27*(fiber-.5)+woven,.67,1.18);
	vec2 hem = min(UV,1.-UV)*extent;
	float edge = min(hem.x,hem.y);
	vec2 distance_px = hem/max(fwidth(p),vec2(.001));
	float coverage = min(distance_px.x,distance_px.y);
	if(framed) {
		float radius = length(p);
		coverage = (.5*extent.x-radius)/max(fwidth(radius),.001);
		cloth *= mix(.68,1.,1.-smoothstep(.418,.503,length(UV-.5)));
	} else {
		float rib = abs(edge-11.3);
		float band = smoothstep(.0,2.,edge)*(1.-smoothstep(12.,14.,edge));
		cloth *= 1.-.195*exp(-.41*rib)+.054*exp(-.28*abs(rib-4.))-.11*exp(-.76*edge);
		float fold = abs(edge-16.7);
		cloth *= 1.-.106*exp(-.97*fold);
		cloth = mix(cloth,vec3(.17,.412,.424),.34*band);
		float seam = smoothstep(.28,.83,cos(.54*(hem.x+hem.y)));
		cloth = mix(cloth,vec3(.38,.216,.12),.41*exp(-.52*fold)*seam);
	}
	vec4 ink = texture(stitches,UV);
	vec2 texel = vec2(1.)/extent;
	float raised = texture(stitches,UV+texel*vec2(-1.6,-1.5)).a;
	float underside = texture(stitches,UV+texel*vec2(1.3,1.3)).a;
	cloth *= 1.-.29*raised*(1.-ink.a);
	// The dye follows the direction of the satin stitches. A single
	// highlight runs along each twist, with warm contact at the stitch foot.
	vec3 dye = ink.rgb/max(.03,ink.a);
	float angle = .53+.83*dye.b-.66*dye.r+.41*dye.g;
	vec2 axis = vec2(cos(angle),sin(angle));
	float lateral = dot(p,axis);
	float twist = dot(p,vec2(axis.y,-axis.x));
	float aa = 1.-smoothstep(1.35,2.14,fwidth(lateral));
	float braid = sin(2.03*lateral+.49*sin(.34*twist));
	float silk = .86+.096*aa*braid+.077*sin(twist*.28+.57*sin(.37*lateral));
	float gleam = pow(max(.0,braid),4.)*.13*aa;
	vec3 needle = dye*silk+vec3(gleam)+vec3(.075)*(.5+.5*direct);
	needle += (underside-raised)*vec3(.15,.125,.097);
	needle += .07*drift*exp(-.00013*dot((UV-finger)*extent,(UV-finger)*extent));
	vec3 color = mix(cloth,needle,ink.a);
	// In the hoop the pencil transfer turns into dyed thread from the hem up.
	if(framed && stitched<1.) {
		float line = smoothstep(.04,.26,1.-dot(dye,vec3(.24,.57,.19)));
		float ribs = smoothstep(.36,.79,cos(1.31*(p.x-.72*p.y)));
		vec3 chalk = cloth*vec3(.27,.51,.54);
		vec3 guide = mix(cloth,chalk,ink.a*line*(.29+.24*ribs));
		float edge_y = 1.-UV.y+.017*sin(p.x*.069+clock*.35);
		float sewn = 1.-smoothstep(stitched-.012,stitched+.018,edge_y);
		color = mix(guide,color,sewn);
	}
	// Narrow folds remain cool, with late sunlight grazing the high points.
	float sun = smoothstep(-.21,.44,object_position.x*.29+object_position.y*.62+.094*sin(clock*.47));
	float shade = 1.-.055*sun+.02*clamp(object_position.z*60.,0.,1.);
	ALBEDO = color*softness*shade*mix(vec3(1.,.975,.918),vec3(.932,.983,1.),sun);
	ALPHA = smoothstep(-.91,.91,coverage);
}
