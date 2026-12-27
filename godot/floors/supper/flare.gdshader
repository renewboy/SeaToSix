shader_type spatial;
render_mode blend_add,cull_disabled,unshaded,depth_draw_never;
uniform float size;
uniform float opacity;
uniform float clock;
uniform float core;
uniform vec3 shade;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX *= size;
}
void fragment(){
	vec2 p=2.*(UV-.5);
	float r=length(p);
	vec2 ray=abs(p)*vec2(1.,16.);
	float beams=exp(-length(ray)*4.) + .55*exp(-length(p*vec2(17.,1.))*4.);
	float glow=exp(-r*6.8)*.75 + .35*(1.-smoothstep(.0,1.,r));
	ALBEDO = vec3(1.,.624,.216)*glow + vec3(1.,.84,.53)*(beams*(.88+.15*sin(3.3*clock))+core*(1.-smoothstep(.29,.305,r)));
	if(core>.9) {
		float halo = 1.-smoothstep(.07,.57,r);
		ALBEDO = vec3(.856,.413,.138)*halo+vec3(.42,.34,.18)*glow;
		if(length(shade)>.001){
			ALBEDO=shade*(.74*halo+.51*glow)*smoothstep(.18,.34,r)+vec3(.11,.09,.048)*glow;
		}
	}
	ALPHA = opacity;
}
