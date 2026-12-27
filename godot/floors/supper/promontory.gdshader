shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D rock : source_color, repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform vec3 disk;
uniform float clock;
uniform bool night;
varying vec3 site;
varying vec3 facing;
void vertex(){
	site=VERTEX;
	facing=normalize(NORMAL);
}
void fragment(){
	vec2 p=vec2(site.x+.54*site.z,site.y+.23*site.z);
	vec3 clay=texture(rock,p*vec2(5.1,7.8)).rgb;
	float ridges=texture(field,p*vec2(.82,2.11)).r;
	float luma=dot(clay,vec3(.4,.43,.17));
	vec3 light=normalize(disk-site);
	float back=abs(dot(normalize(facing),light));
	float fade=smoothstep(.632,1.13,-site.z);
	float altitude=smoothstep(.08,.177,site.y);
	float haze=(1.-altitude)*(.23+.58*fade)*(.47+.65*ridges);
	float reflection=(.5+.33*back+.52*luma+.28*ridges);
	vec3 mineral=COLOR.rgb*reflection;
	mineral=mix(mineral,vec3(.83,.435,.389),haze*.67);
	mineral+=vec3(.047,.013,.022)*luma;
	float stonework=smoothstep(.035,.063,site.y-.084)*(.43+.57*back);
	if(COLOR.r>.78){
		mineral=mix(vec3(.977,.411,.119),vec3(1.,.983,.65),.69+.21*sin(clock*3.3));
	}else{
		mineral+=vec3(.087,.038,.029)*stonework;
	}
	if(night && COLOR.r<.78){
		mineral=mix(vec3(.016,.063,.129),vec3(.14,.241,.374),fade*.76);
		mineral+=vec3(.037,.076,.093)*(min(1.,reflection)+stonework);
		mineral+=vec3(.067,.142,.15)*haze;
	}
	ALBEDO=mineral;
}
