shader_type canvas_item;
render_mode unshaded;
#include "res://travel/views.gdshaderinc"
uniform vec2 stitch;
uniform vec2 knot;
uniform vec2 tip;
uniform float handover;
uniform bool reflection = false;
uniform int earlier_kind;
uniform int later_kind;
uniform sampler2D earlier : source_color, filter_linear, repeat_disable;
uniform sampler2D later : source_color, filter_linear, repeat_disable;
uniform float across;
uniform float swell_time;
uniform vec4 centres;
uniform vec4 wake;

vec3 pool(sampler2D scene, int kind, vec2 p) {
	if (kind==0) return arriving(p);
	if (kind==2) return linen_over(evening(texture(scene,frame_uv(p)).rgb),p);
	return evening(texture(scene,frame_uv(p)).rgb);
}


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
	vec2 centre=glint(u);
	if(reflection){
		vec2 start=earlier_kind==0 ? centre : centres.xy;
		vec2 stop=later_kind==0 ? centre : centres.zw;
		centre=mix(start,stop,across);
		centre.y-=sin(PI*across)*71.;
		float dist=length(pixel-centre);
		// A curved capillary front refracts the actual object underneath.
		// Trailing splashes are spaced like the two leaders and the red tail.
		vec2 v=wake.xy;
		vec2 rel=pixel-centre;
		vec2 q=vec2(dot(v,rel),dot(vec2(-v.y,v.x),rel));
		float span=24.+19.*wake.z;
		float crest=q.x+q.y*q.y/(span*1.7)-6.;
		float foam=bell(q.y/span)*bell(crest/5.);
		float wash=bell(q.y/(span*1.2))*bell((crest+14.)/24.);
		p+=v*(.0037*foam-.0019*wash);
		float front=1.91*across-.34-p.y-.097*sin(4.*p.x+1.3*swell_time)-.02*sin(23.*p.x-3.*swell_time);
		float edge=bell(front*6.);
		vec2 offset=vec2(.0013*sin(p.y*65.),.004*cos(dist*.033-6.*swell_time))*edge;
		float ratio=smoothstep(-.16,.16,front);
		if(ratio<.001) c=pool(earlier,earlier_kind,p);
		else if(ratio>.999) c=pool(later,later_kind,p);
		else c=mix(pool(earlier,earlier_kind,p+offset),pool(later,later_kind,p-offset),ratio);
		c+=vec3(.036,.086,.086)*edge;
		c=mix(c,vec3(.085,.53,.59),.34*wash);
		c+=vec3(.67,.91,.85)*foam*(.68+.22*sin(q.y*.59+9.*swell_time));
		for(int j=0;j<3;j++){
			float k=float(j);
			float lag=29.+22.*k+(j==2?35.-27.*wake.w:0.);
			vec2 fish=q+vec2(lag,10.*sin(5.6*swell_time-k*1.7));
			float little=bell(length(fish/vec2(6.,2.6)));
			c+=little*(j==2?vec3(1.,.32,.12):vec3(.72,.97,.96));
		}
	}
	vec2 d=pixel-centre;
	float r=length(d);
	if(r<255.){
		float t=reflection ? swell_time : u*4.08;
		float dust=0.;
		for(int i=1;i<=11;i++){
			float f=float(i)/11.;
			float moment=max(0.,u-.079*f);
			vec2 fleck=reflection ? centre-vec2(21.*sin(swell_time*3.),62.)*f : glint(moment);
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
