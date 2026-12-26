shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"
uniform vec2 stitch;
uniform vec2 knot;
uniform vec2 tip;
uniform float handover;

vec2 glint(float u) {
	float s=smoothstep(.061,.423,u);
	float t=smoothstep(.318,.823,u);
	vec2 v=mix(stitch,vec2(798.,328.),s);
	v+=vec2(-211.,-93.)*sin(PI*s);
	v=mix(v,vec2(985.,350.),t);
	v+=vec2(66.,177.)*sin(PI*t);
	vec2 bamboo=mix(tip,knot,smoothstep(.889,.962,u));
	return mix(v,bamboo,smoothstep(.811,.892,u));
}
float bell(float x){
	return exp(-x*x);
}

void fragment(){
	vec2 p=stage_uv(UV);
	float u=progress;
	// From the moment the sash clears the picture until the descent, the
	// cameras have identical rays, surf, boat and bird positions. Only the
	// lighting and cloud volume differ between the two sides of the bay.
	vec3 c;
	if (u<handover-.042) c=departing(p);
	else if (u>handover) c=arriving(p);
	else c=mix(departing(p),arriving(p),smoothstep(handover-.042,handover,u));

	vec2 pixel=p*STAGE_EXTENT;
	vec2 d=pixel-glint(u);
	float r=length(d);
	if(r<255.){
		float t=u*4.08;
		float dust=0.;
		for(int i=1;i<=11;i++){
			float f=float(i)/11.;
			float moment=max(0.,u-.079*f);
			vec2 fleck=glint(moment);
			fleck+=vec2(sin(67.*f+3.*t)*14.,cos(26.*f+.9*t)*17.)*f;
			dust+=bell(length(pixel-fleck)/(3.6-1.78*f))*(1.-f);
		}
		float light=smoothstep(0.,.053,u)*(1.-smoothstep(.92,.995,u));
		float rays=bell(d.x/1.86)*bell(d.y/32.)+bell(d.y/1.71)*bell(d.x/39.);
		c+=light*(vec3(1.,.59,.12)*(.84*bell(r/17.)+.31*bell(r/51.))
			+vec3(1.,.89,.55)*(1.53*bell(r/6.)+.62*rays+.72*dust));
	}
	COLOR=vec4(c,1.);
	COLOR.a *= dissolve_in;
}
