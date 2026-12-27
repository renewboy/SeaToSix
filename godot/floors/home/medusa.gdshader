shader_type spatial;
render_mode cull_disabled, blend_mix, unshaded, depth_draw_never;
uniform vec4 silk : source_color;
uniform float phase;
uniform float clock;
uniform float ping;
uniform float glow;
uniform vec2 lean;
uniform sampler2D sampler_art : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform vec2 stitch;
varying vec3 original;
varying vec2 panel;
varying float fold;

void vertex() {
	original=VERTEX;
	panel=UV2;
	vec3 p=VERTEX;
	float travel=max(0.,-p.y);
	float t=clock*3.41+phase;
	float squeeze=sin(t+4.13*p.y);
	float sweep=clock*2.17+phase-6.8*travel;
	float a=atan(p.z,p.x+.000001);
	float edge=.017*sin(12.*a-t*.31)*smoothstep(.11,.38,length(p.xz));
	float rim=exp(-abs(p.y)*7.);
	p.xz*=1.+.107*squeeze+.124*ping;
	p.y+=.038*sin(t-.33)+.014*cos(t+9.*p.y)+rim*edge;
	p.y*=1.-.071*squeeze;
	p.x+=(.114*sin(sweep)+.041*sin(1.73*sweep+panel.y)-lean.x*.44)*travel;
	p.z+=(.085*cos(sweep+panel.y)-.38*lean.y)*travel;
	fold=.5+.5*squeeze;
	VERTEX=p;
}

void fragment(){
	float phase_t=clock*1.67+phase;
	vec3 edge_color=vec3(1.,.916,.667);
	vec3 core=vec3(.977,1.,.956);
	vec3 pearl=silk.rgb;
	vec3 dye=pearl;
	float alpha=.0;
	float t=UV.y;
	float v=UV.x;
	if(panel.x<.5){
		// The twelve radial canals follow the lobes of the pulsing bell.
		vec3 n=normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
		float rim=pow(1.-abs(dot(VIEW,n)),1.52);
		float rib=.5+.5*cos(v*TAU*12.+.66*sin(t*6.+phase));
		float seam=pow(rib,23.);
		float fleck=pow(.5+.5*cos(v*TAU*48.+t),7.);
		float lip=smoothstep(.797,.976,t);
		float line=exp(-102.*abs(t-.91));
		float corona=pow(.5+.5*sin(t*15.6+phase_t),6.);
		dye=mix(pearl*.71,pearl,.34+.55*rib);
		dye=mix(dye,core,.43*rim+.214*seam+.26*corona+.19*fold);
		dye=mix(dye,edge_color,.82*line+.5*lip*fleck);
		alpha=clamp(.30+.45*rim+.2*rib+.14*seam+.31*lip+.09*ping,.0,.914);
		// Each lantern carries a real piece of the player's embroidery.
		vec2 window=(original.xy-vec2(0.,.179))*vec2(2.73,-3.43);
		if(original.z>.18 && max(abs(window.x),abs(window.y))<.58){
			vec4 ink=texture(sampler_art,stitch+window*vec2(.106,.203));
			dye=mix(dye,ink.rgb/max(.04,ink.a),ink.a*.87);
			alpha=max(alpha,ink.a*.96);
		}
	} else if(panel.x<1.5) {
		float border=smoothstep(.19,.48,abs(v-.5));
		dye=mix(pearl,edge_color,.41*border+.24*fold);
		alpha=.16+.27*border+.16*fold;
	} else {
		dye=mix(pearl,core,.34+.22*fold);
		alpha=.56+.22*sin(5.*phase_t+original.y*32.);
	}
	ALBEDO=.93*dye+vec3(.128,.071,.038)*glow+ping*edge_color*.104;
	ALPHA=alpha;
}
