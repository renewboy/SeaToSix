shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float turn;
uniform float through;
uniform sampler2D inlet_view : filter_linear, repeat_disable;
uniform float clock;
uniform float glint;
uniform sampler2D waves : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 n;
varying vec3 point;

void vertex(){
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	point = VERTEX;
}

float soft(float d,float r){
	float feather=clamp(.72*fwidth(d),.003,.05);
	return 1.-smoothstep(r-feather,r+feather,abs(d));
}

vec3 inlet(vec2 q, vec3 ray){
	vec2 warp = texture(waves, q*.095 + clock*vec2(-.003,.011)).rg-.5;
	float y = q.y + .058*sin(q.x*3.1) + .035*ray.y;
	float x = q.x+.063*ray.x;
	vec3 sky = mix(vec3(1.,.705,.418),vec3(.394,.462,.756),smoothstep(.013,.81,-y));
	float cloud = texture(waves, q*vec2(.096,.22) + vec2(.57,.31)).b;
	sky += vec3(.184,.125,.19)*smoothstep(.39,.74,cloud);
	float distance = length(vec2(x+.32-.415*turn, y+.261));
	sky += vec3(.95,.39,.122)*exp(-distance*4.9);
	sky=mix(sky,vec3(1.,.991,.712),soft(distance,.129));
	// The little breakwater turns with the silver bowl.
	float cape=.18*exp(-abs(x+.57)*2.)+.026*sin(x*17.)+.01*sin(x*31.);
	vec3 land=mix(vec3(.188,.266,.376), vec3(.461,.244,.243),smoothstep(-.6,.36,x));
	sky=mix(sky, land, smoothstep(-.015,.0,y+cape)*smoothstep(.02,.31,abs(x-.18)));
	float lighthouse=soft(x-.456,.026+.018*y)*smoothstep(-.245,-.233,y);
	sky=mix(sky,mix(vec3(.83,.295,.147),vec3(.99,.914,.737),step(-.19,y)),lighthouse);
	sky=mix(sky,vec3(.31,.185,.184),soft(y+.249,.017)*soft(x-.456,.042));
	float band=.5+.5*sin(114.*y+6.*warp.x+17.*warp.y-clock*2.);
	vec3 bay=mix(vec3(.23,.563,.70),vec3(.038,.21,.343),smoothstep(.01,.77,y));
	float sun_path = exp(-abs(x+.31-.415*turn+warp.x*.41)*6.);
	bay+=sun_path*vec3(1.17,.771,.338)*(.25+.87*band);
	bay+=warp.y*.44+vec3(.16,.14,.12)*smoothstep(.88,.93,band);
	return mix(sky,bay,smoothstep(-.008,.009,y+.008*warp.y));
}

void fragment(){
	vec3 v=normalize(world-CAMERA_POSITION_WORLD);
	vec3 r=reflect(v,normalize(n));
	vec3 deep=vec3(.081,.116,.165);
	vec3 metal=mix(vec3(.194,.157,.122),vec3(.73,.789,.812),smoothstep(-.51,.57,r.y));
	float window=soft(r.x+.32,.084);
	metal=mix(metal,deep,.65*window);
	metal+=vec3(.66,.45,.196)*exp(-abs(r.x-.424)*17.);
	metal+=vec3(.22,.159,.065)*smoothstep(.8,.99,r.y);
	if(UV.y<.5 && n.y>0.){
		vec2 q=vec2(point.x/.046,point.z/.063);
		float border=smoothstep(.81,.993,UV.x);
		vec3 view=inlet(q,r);
		if (through>0.) {
			vec2 uv=mix(.5+.445*q+.036*r.xz,SCREEN_UV,smoothstep(.16,.98,through));
			view=mix(view,texture(inlet_view,uv).rgb,through);
		}
		metal=mix(view,metal,.048*(1.-through)+.952*border);
		metal+=vec3(.43,.334,.164)*soft(UV.x-.992,.022);
	} else if (UV.y>.5){
		float grip=UV.y-1.;
		float edge=abs(UV.x);
		float accent=soft(edge-.714,.066);
		float scroll=soft(length(vec2(UV.x,(grip-.836)*12.))-.47,.051)*step(.67,grip);
		metal = mix(metal,deep,.16+.41*max(accent,scroll));
		metal += vec3(.63,.46,.214)*smoothstep(.82,.98,edge);
		float sparkle = length(vec2(UV.x,grip*12.-10.25));
		metal += vec3(1.,.738,.27)*exp(-sparkle*4.1)*(.59+.28*sin(4.*clock));
	} else {
		metal *= .72;
		metal += vec3(.18,.115,.07)*smoothstep(.88,.99,UV.x);
	}
	ALBEDO=metal+vec3(.45,.34,.146)*glint+(.18+.06*r.y)*vec3(1.,.87,.62)*pow(1.-abs(dot(v,normalize(n))),3.);
}
