shader_type canvas_item;
render_mode unshaded;
uniform float cover;
uniform float finish;
uniform vec2 margin;

void fragment() {
	vec2 p = UV*(1.+2.*margin)-margin;
	float y = p.y;
	float page = max(cover,finish);
	float sea = smoothstep(0.62-0.06*page,1.03,y);
	float halo = 1.0-smoothstep(0.04,0.52,abs(UV.x-0.5));
	float corner = 1.0-smoothstep(0.0,0.19,length((p-vec2(0.95,0.0))*vec2(1.0,0.88)));
	float ink = sea * mix(0.31+0.43*halo,0.93-0.3*halo,page)+0.48*corner;
	ink *= 1.-.71*smoothstep(1.,1.39,y);
	COLOR = vec4(mix(vec3(0.05,0.16,0.225),vec3(0.035,0.17,0.19),y), ink);
}
