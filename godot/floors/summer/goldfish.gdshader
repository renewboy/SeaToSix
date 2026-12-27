shader_type spatial;
render_mode cull_disabled, unshaded, specular_disabled;
uniform sampler2D fibre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 paper : source_color;
uniform vec4 border : source_color;
uniform float phase;
uniform float clock;
uniform float wind;
uniform float glint;
varying vec3 local;
varying vec2 part;

void vertex() {
	vec3 p=VERTEX;
	part=UV2;
	float reach=max(.0,-p.y-.18);
	float t=clock*4.2+phase;
	float wave=sin(t-reach*5.7);
	p.x+=wind*reach*(.14*wave+.08*sin(t*.78-reach*11.));
	p.z+=wind*reach*(.156*cos(t*.66-reach*5.)+.069*sin(13.*reach+t));
	p.y+=.039*wind*reach*cos(t-reach*5.7);
	float wing=smoothstep(.27,.66,abs(p.x))*(1.-smoothstep(.01,.24,reach));
	p.z+=.115*wing*sin(t+p.x*.77);
	local=VERTEX;
	VERTEX=p;
}
float band(float x,float width){
	return 1.-smoothstep(width,width+max(.001,.67*fwidth(x)),abs(x));
}
void fragment(){
	vec3 pale=vec3(1.,.924,.691);
	vec3 gold=vec3(.994,.69,.205);
	vec3 opal=vec3(.995,.985,.907);
	vec3 dye=paper.rgb;
	vec3 ink=border.rgb;
	float u=abs(UV.x-.5)*2.;
	float v=UV.y;
	if(part.x<.5){
		float scales=v+.045*u*u;
		vec2 grid=vec2(UV.x*6.,scales*9.);
		grid.x+=.5*mod(floor(grid.y),2.);
		vec2 cell=vec2(fract(grid.x)-.5,fract(grid.y));
		float line=length(cell*vec2(1.18,.95));
		float body=smoothstep(.39,.456,scales);
		dye=mix(dye,ink,body*(.076+.46*cell.y));
		dye=mix(dye,pale,.75*body*band(line-.789,.049));
		float cap=v+.101*u*u;
		dye=mix(dye,ink,band(cap-.39,.023));
		dye=mix(dye,gold,band(cap-.39,.009));
		dye=mix(dye,ink,.87*smoothstep(.88,.99,u));
		dye=mix(dye,gold,band(u-.9,.013));
		vec2 e=vec2((u-.492)*.246,v-.202);
		dye=mix(dye,ink,1.-smoothstep(.076,.081,length(e)));
		dye=mix(dye,opal,1.-smoothstep(.061,.067,length(e)));
		dye=mix(dye,vec3(.058,.134,.19),1.-smoothstep(.039,.042,length(e+vec2(.012,.003))));
		dye=mix(dye,opal,1.-smoothstep(.011,.017,length(e+vec2(.019,.016))));
		dye=mix(dye,pale,band(v-.047,.011));
	} else if(part.x<2.5){
		float along=part.x<1.5 ? UV.x : UV.y;
		float strip=part.x<1.5 ? UV.y : UV.x;
		float rib=abs(fract(strip*6.)-.5);
		dye=mix(pale,dye,clamp(.38+.88*along,.0,1.));
		dye=mix(dye,ink,.71*band(rib,.047));
		dye=mix(dye,ink,band(along-.94,.074));
		dye=mix(dye,gold,band(along-.862,.021));
	} else {
		dye=mix(dye,gold,smoothstep(.35,.69,sin(UV.y*16.3)));
		dye=mix(dye,ink,step(.82,u));
	}
	if(COLOR.r<.999) dye=COLOR.rgb;
	float grain=texture(fibre,local.xy*2.1).r;
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	float shade=.82+.21*abs(dot(n,normalize(vec3(-.4,.8,.78))));
	float glow=glint*(.086+.041*sin(clock*4.+local.y*6.));
	ALBEDO=dye*shade*(.868+.234*grain)+.05*gold+glow*pale;
}
