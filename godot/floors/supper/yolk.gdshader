shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://floors/supper/afterglow.gdshaderinc"
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float light;
varying vec3 sight;
varying flat vec3 solar;
uniform float sun_shape;
uniform sampler2D texture_salt : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 at;

void vertex(){
	at=VERTEX;
	float ripple=sin(UV.x*TAU*7.0)+.33*sin(UV.x*TAU*16.);

	VERTEX.y+=.00044*ripple*smoothstep(-.008,0.,at.y);
	VERTEX.xz+=(.023*ripple+vec2(.011,-.014))*VERTEX.xz;
	VERTEX.z*=.961;
	VERTEX.xz=mix(VERTEX.xz,at.xz,sun_shape);
	VERTEX.y *= 1.-.984*sun_shape;
	solar = MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD;
	sight = solar+mat3(MODEL_MATRIX)*VERTEX;
}

void fragment(){
	// In open water the ray on the sky sphere also covers the disk.
	// Avoid a second MSAA silhouette at the same angular radius.
	if(sun_shape>.9999) discard;
	vec2 q = at.xz - vec2(.001,-.003);
	float salt=texture(texture_salt,q*5.3).r;
	float oil=texture(texture_salt,q*17.).g;
	float r=length(q);
	float yolk=1.-smoothstep(.0206,.0219,r+.001*(salt-.44));
	float shell=1.-smoothstep(-.002,.0004,at.y);
	vec3 porcelain=mix(vec3(.87,.931,.861),vec3(.982,.926,.767),salt);
	porcelain=mix(porcelain,vec3(.57,.692,.704)+salt*.19,shell);
	float amber=smoothstep(.011,.019,r + .007*(salt-.51));
	vec3 center=mix(vec3(.934,.335,.028),vec3(1.,.68,.084),amber);
	vec3 c=mix(porcelain,center,yolk);
	float granules=smoothstep(.424,.686,oil);
	c*=.896+salt*.117+.145*granules;
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 horizon = vec3(.0);
	if(sun_shape>.001) horizon = evening(sight,solar,clock,field);
	ALBEDO=c*(1.-sun_shape);
	SPECULAR=.31*(1.-sun_shape);
	ROUGHNESS=mix(.391,.283+.119*granules,yolk);
	EMISSION=mix(c*(.157+.311*yolk+.094*rim) + vec3(1.,.661,.182)*light*(.45+.62*yolk),horizon,sun_shape);
}
