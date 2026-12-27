extends "./links.gd"
var lane
var square
var printed := false
var last:float
var base_pose: Transform3D
var base_angle := 0.

const PRINT_UNIFORMS := """
uniform sampler2D performance : source_color, filter_linear, repeat_disable;
uniform float rise_through;
uniform vec2 center_on_fabric;
"""
const THEN := """
    vec2 lens = SCREEN_UV-center_on_fabric;
    vec2 cloth_pos = vec2(UV.x-.54,UV.y-.376);
    float p = rise_through;
    float disappear = smoothstep(.47,.97,p);
    float phase = .7*clock;
    float loom_wave = sin(18.*UV.y+4.4*UV.x-4.9*phase)+.57*sin(30.*UV.x+2.8*phase+5.*UV.y);
    float distance_uv = length(cloth_pos*vec2(1.1,.87));
    float front = distance_uv-smoothstep(.0,.93,p)*.86-.014*loom_wave;
    float portal_open = (1.-smoothstep(-.09,.08,front))*smoothstep(.0,.34,p);
    float whitewater = exp(-abs(front)*44.)*smoothstep(.0,.23,p)*(1.-smoothstep(.55,.76,p));
    vec2 currents=vec2(.009*sin(21.*UV.y+3.9*phase)+.006*sin(31.*UV.x-3.*phase),
        .012*sin(27.*UV.x+4.*phase)+.006*sin(29.*UV.y-1.7*phase));
    vec2 of = mix(vec2(.481,.55),vec2(.413,.576),disappear);
    vec2 market_uv = lens/vec2(1.28)+of+currents*(1.-disappear);
    vec3 imprint = texture(performance,market_uv).rgb;
    imprint = mix(imprint*vec3(.76,.95,1.018)+.125*water+.056*ripple,imprint,disappear);
    float contact_portal_open = portal_open*(.73+.27*disappear);
    ALBEDO*=1.-contact_portal_open;
    EMISSION=mix(EMISSION,imprint,contact_portal_open)+whitewater*vec3(.61,.89,.99)*(.33+.23*loom_wave);
    SPECULAR=.5*(1.-contact_portal_open);
}
"""

func dress() -> void:
	printed=true
	square=book.rooms[1]
	square.fit(root.size,book.margin)
	square.wake_room(false)
	lane=square.actor
	lane.returning=false
	lane.unlocked={}
	for i in 22:lane.unlocked[i]=true
	lane.enter_room({})
	lane.start_reward()
	lane.set_process(false)
	lane.sound._leaving=true
	for k in 20:lane._process(DT)
	for i in [1,2,3,0]:
		var site:Vector2=lane.fork_points()[i]
		lane.press(site)
		for n in 4:lane._process(DT)
		lane.release(site)
		for n in 3:lane._process(DT)
	assert(lane.concert.live)
	var mat:ShaderMaterial=a.cloth
	var params := {}
	for key in mat.shader.get_shader_uniform_list():
		params[key.name]=mat.get_shader_parameter(key.name)
	var sh := Shader.new()
	var code: String = mat.shader.code
	code=code.replace("render_mode cull_disabled;","render_mode cull_disabled;\n"+PRINT_UNIFORMS)
	sh.code=code.left(code.rfind("}"))+THEN
	mat.shader=sh
	for key in params:
		if params[key]!=null: mat.set_shader_parameter(key,params[key])
	mat.set_shader_parameter("performance",square.view.get_texture())
	mat.set_shader_parameter("rise_through",0.)
	last=410.
	print("Cameras ",square.view.size," / ",a.get_viewport().size)

func under_sheet(t:float) -> void:
	if t<450.: return
	if not printed: dress()
	while last+.00001<t:
		var delta := minf(1.,t-last)
		lane._process(delta*DT)
		last+=delta
	if t>536.:
		book._active.present(false)
		square.present(true)
		return
	var lens:Camera3D=a.lens
	var pivot:Vector3=a.room.position+a.cloth_at(Vector2(.53,.376))
	var uv:Vector2=a.at(pivot)/Vector2(1600,900)
	var enter := smoothstep(490.,535.,t)
	var dive := smoothstep(486.,535.,t)
	var eye:Vector3 = lens.global_position.lerp(pivot,.555*dive)
	var target:Basis=Basis.looking_at(eye.direction_to(pivot),Vector3.UP)
	lens.global_transform=Transform3D(lens.global_basis.slerp(target,dive),eye)
	lens.angle=lerpf(lens.angle,22.5,dive)
	lens.force_update_transform()
	var mid:Vector2 = a.at(pivot)/Vector2(1600,900)
	a.cloth.set_shader_parameter("rise_through",enter)
	a.cloth.set_shader_parameter("center_on_fabric",mid.lerp(Vector2(.5,.5),smoothstep(.5,.97,enter)))
	a.caustics.set_shader_parameter("swell",.58*a.dive*(1.-smoothstep(.32,.9,enter)))
	if t>497.:
		a.skiff.scale*=maxf(.001,1.-smoothstep(497.,521.,t))
	if t>519.:
		a.skiff.hide()
	if absf(t-roundf(t))<.0001 and int(t)%10==0:
		print("CONTACT ",t," uv ",uv," focused ",mid," age ",lane.concert.age)
