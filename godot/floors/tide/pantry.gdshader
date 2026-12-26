shader_type spatial;
render_mode cull_disabled;
#include "res://world/architecture/reflection.gdshaderinc"
uniform bool citrus = false;
varying vec3 point;
varying vec3 world_n;
varying flat float item;
varying flat float variant;

void vertex() {
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;
	item=UV2.x;
	variant=UV2.y;
}

float grit(vec3 p) {
	vec3 d=fract(p*vec3(.1031,.0971,.0933));
	d+=dot(d,d.zxy+31.32);
	return fract((d.x+d.y)*d.z);
}

float ink(float q,float r){
	float pixel=clamp(fwidth(q),.001,.091);
	return 1.-smoothstep(r-pixel,r+pixel,abs(q));
}

vec3 label(vec2 p, vec3 bg, vec3 motif) {
	vec3 milk=vec3(.952,.876,.664);
	vec3 print=bg;
	float g=mod(variant,3.);
	float motif_ink=0.;
	if(g<.5) {
		p.x*=1.18;
		float disc=length(p);
		float segments=ink(sin(4.*atan(p.y,p.x+.0001)),.102);
		motif_ink=ink(disc-.59,.047)+ink(disc,.472)*(1.-segments);
	} else if(g<1.5) {
		for(int j=0;j<3;j++){
			motif_ink+=ink(p.y+float(j)*.274-.026+.11*sin(p.x*7.1),.057);
		}
		motif_ink+=ink(length(p-vec2(-.17,.38)),.241);
	} else {
		float edge=length(p*vec2(.87,1.21));
		float fin=step(.23,p.x)*ink(p.y,.32*abs(p.x-.31));
		motif_ink=ink(edge,.399)+fin;
		motif_ink*=1.-ink(length(p-vec2(-.248,.069)),.065);
	}
	print=mix(print,motif,clamp(motif_ink,0.,1.));
	print=mix(print,milk,.91*ink(abs(p.y)-.837,.043));
	return print;
}

void fragment() {
	vec3 n=normalize(world_n);
	vec3 to_eye = normalize(point-CAMERA_POSITION_WORLD);
	vec3 ray = reflect(to_eye,n);
	vec3 sky=reflected_arches(ray,point);
	float edge=pow(1.-clamp(abs(dot(to_eye,n)),0.,1.),2.);
	float dust=grit(floor(point*720.))-.5;
	float source=dot(ray,normalize(vec3(.38,.85,.44)));
	float gloss=pow(max(0.,source),36.);
	float height=UV.y;
	float u=UV.x;
	vec3 color=COLOR.rgb;
	vec3 field=color;
	vec3 light=vec3(.061,.047,.027);
	float rough=.69;
	float spec=.2;
	if(item <= 3.0) {
		vec3 glass=mix(color*.84,vec3(.086,.241,.21),.28+.25*step(1.,item));
		float level=item==3.? .741 : .601;
		color=mix(glass,COLOR.rgb*.91,1.-smoothstep(level-.01,level+.018,height));
		color+=.14*ink(height-level,.006);
		color+=.095*ink(height-.066,.013);
		light+=sky*(.083+.37*edge)+vec3(.853,.811,.741)*(.29*gloss);
		float width=item==3. ? .226 : .17;
		float mid=item==0. ? .336 : .367;
		vec2 q=vec2((u-.5)*8.,(height-mid)/width);
		if(abs(q.y)<1. && abs(q.x)<1.41) {
			vec3 cream=vec3(.954,.842,.641);
			vec3 ink_dye=item==0.? vec3(.104,.378,.424):field;
			color=label(q,cream,ink_dye);
			light*=.38;
		}
		rough=.32;
		spec=.35;
	} else if(item==4.) {
		color=label(vec2((u-.5)*6.28,(height-.5)*2.17),color,vec3(.97,.873,.671));
		if(height<.068||height>.926) color=vec3(.64,.63,.547);
		light+=sky*(.08+.25*edge);
		rough=.47;
	} else if (item==5.) {
		color*=.87+.09*sin(73.*height)+.12*dust;
		color=mix(color,vec3(.977,.842,.572),.88*ink(height-.515-.041*cos(TAU*u*7.),.016));
		color*=1.-.41*smoothstep(.76,.83,height);
		light+=sky*(.061+.219*edge);
	} else if (item==7.) {
		rough=.32;
		spec=.44;
		light+=sky*(.176+.23*edge);
	} else if(item==9.) {
		float warmth=max(0.,dot(n,normalize(vec3(.72,.65,.29))));
		if (citrus) color = mix(vec3(.904,.241,.025),vec3(1.,.435,.027),height);
		color*=.67+.35*smoothstep(.09,.61,height)+dust*.13;
		light+=color*(.11+.17*warmth)+.19*gloss;
		rough=.51;
	}
	ALBEDO=color*(.916+dust*.053);
	EMISSION=light+.042*color;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
