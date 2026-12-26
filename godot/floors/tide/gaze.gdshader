shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 aim;
varying vec2 iris;
varying float lid;
varying float side;

void vertex() {
	vec2 q = UV*2.-1.;
	side = UV2.x;
	float rim = sqrt(max(0.,1.-q.x*q.x));
	float open = 1.-.971*aim.z;
	float y = q.y * rim * open + .081*q.x*side-.092*aim.z;
	float x = VERTEX.x;
	float v = y*.046+.012;
	float ny = v/.179;
	float nx = x/(.211-.018*ny);
	float m = exp(-pow(abs(abs(x)-.034)/.066,2.)-pow(abs(v+.065)/.058,2.));
	float depth = sqrt(max(0.,1.-nx*nx-ny*ny))*(.178+.032*m);
	float curve = rim*rim*(1.-q.y*q.y);
	VERTEX = vec3(x,v,depth+.0019+.018*open*curve);
	iris = vec2(q.x,y);
	lid = curve*open;
}

void fragment() {
	vec2 q = iris-aim.xy;
	float r = length(iris);
	float edge = smoothstep(.824,.94,r);
	float grain = .5+.5*sin(63.*atan(q.y,q.x+.00001)+14.*length(q));
	vec3 honey = vec3(.855,.597,.261);
	vec3 gem = mix(honey,vec3(.318,.663,.423),.55+.41*iris.x);
	vec3 col = gem*(.671+.21*grain-.28*iris.y);
	col = mix(col,vec3(.18,.094,.031),edge);
	float pupil = length(q*vec2(1.47,.972));
	col = mix(col,vec3(.064,.041,.047),1.-smoothstep(.64,.73,pupil));
	col += vec3(.154,.223,.25)*smoothstep(.17,.65,iris.y)*smoothstep(.04,.36,lid);
	col += vec3(1.,.946,.803)*(1.-smoothstep(.105,.147,length(q-vec2(.088,.289))));
	col += vec3(.56,.76,.88)*(1.-smoothstep(.034,.074,length(q-vec2(-.099,.417))));
	vec2 glint = abs(q-vec2(.196,-.176));
	col += aim.w*vec3(.928,.698,.242)*(.8*exp(-length(glint)*10.)+
		.61*exp(-min(glint.x,glint.y)*54.)*(1.-smoothstep(.063,.164,length(glint))));
	ALBEDO = mix(vec3(.141,.071,.035),col,smoothstep(.051,.182,lid));
}
