extends SceneTree
## Exercise the two rewards in memory. Optional --frames=/absolute/folder
## captures the real viewport at the same beats as the headless assertions.
const Street := preload("res://floors/tide/return_wave.gd")
const Alley := preload("res://main.gd")
const POINTS := [Vector2(324,464),Vector2(785,490),Vector2(1296,452)]
var street: Street
var alley: Alley
var folder := ""
var errors := 0
var checks := 0
var earned: Array[int] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):
			folder = arg.trim_prefix("--frames=")
	if not folder.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()


func check(ok: bool, issue: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error(issue)


func snap(label: String) -> void:
	if folder.is_empty():
		return
	await process_frame
	for i in 3:
		RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	check(image.get_size()==root.size,"Viewport cropped "+label)
	check(image.save_jpg(folder.path_join(label+".jpg"),.96)==OK,"Could not capture "+label)


func strike(i: int) -> void:
	var p := street.fork_points()[i]
	check(Rect2(0,0,1600,900).has_point(p),"Instrument lies outside reach")
	street.press(p)
	street.advance(.12)
	street.release(p)
	street.advance(.11)


func until_beat(t: float) -> void:
	street.advance(maxf(0.,t-street.concert.age))


func check_street() -> void:
	street = Street.new()
	root.add_child(street)
	street.set_process(false)
	street.lens.fit(root.get_visible_rect().size)
	street.unlocked = {0:true,1:true,2:true,3:true}
	street.discovery.connect(earned.append)
	street.enter_room({})
	street.sound.enter(1)
	street.start_reward()
	var c := street.concert
	street.advance(.5)
	check(street.fork_hints().size()==4 and not c.live,"Missing instruments")
	strike(1)
	strike(1)
	strike(2)
	street.advance(3.1)
	strike(3)
	check(c.order==[1,2,3] and not c.live,"A duplicate or slow note changed the order")
	await snap("street-instruments")
	strike(0)
	check(c.live and c.passes==1 and c.performance==[1,2,3,0],"Wrong four-note answer")
	check(street.sound.piano.stream==street.sound.PERFORMANCES[&"street_show"][0],"Street music missing")
	check(street.fork_hints().is_empty() and street.fork_points().is_empty(),"HUD covers the moving stage")
	for beat in 4:
		until_beat(.53+.75*beat)
		check(c.featured==c.performance[beat],"Missed the player's voice %d"%beat)
	until_beat(3.66)
	await snap("street-relay")
	street.press(Vector2(531,341))
	street.drag(Vector2(957,512))
	street.advance(.24)
	check(c._steer.length()>.33 and c.live,"The chorus ignored the player's gust")
	street.release(Vector2(957,512))
	until_beat(6.75)
	check(c.passes==1 and c.order.is_empty(),"Touch during playback triggered another score")
	check(street.parade._school.visible and street.parade._silk.visible,"Missing swimming school")
	check(street.shop.orchard.visible and street.creatures.swimmers[0].visible and street.creatures.swimmers[5].visible,"Missing external voices")
	check(street.shop.orchard.multimesh.visible_instance_count==54,"Concert left no room for the moving water")
	await snap("street-crossing")
	until_beat(9.02)
	check(street.crest.distance_to(street.creatures.kitten.palm_point())<.02,"Final beat missed the paw")
	until_beat(9.53)
	check(street.parade._pearl.visible and street.parade._pearl.position.distance_to(street.crest)<.041,"Light left the moving paw")
	await snap("street-paw")
	until_beat(11.22)
	await snap("street-release")
	until_beat(12.15)
	check(not c.live and not street.parade.visible and street.fork_points().size()==4,"No street replay after 12s")
	street.sound.set_muted(true)
	for i in [2,0,3,1]:
		strike(i)
	check(c.passes==2 and c.performance==[2,0,3,1],"Second order was lost")
	until_beat(7.35)
	await snap("street-reverse")
	street.cancel()
	check(not c.live and not street.sound._performing and not street.parade.visible,"Interrupted street score survived")
	street.sound.set_muted(false)
	street.revisit_fork()
	check(street.fork_hints()==PackedInt32Array([2]) and street.routes.is_empty(),"Concert changed first-floor progress")
	street.shop.flotilla(street.clock,true,.8,.0,.0,.5)
	check(street.shop.orchard.multimesh.visible_instance_count==-1 and street.shop.spill.material_override.get_shader_parameter("current")==Vector3.ZERO,"Concert circulation leaked to fruit route")
	street.queue_free()


func wait_alley(seconds: float) -> void:
	for k in ceili(seconds*60.):
		alley._frame(1./60.)


func until_chorus(t: float) -> void:
	wait_alley(maxf(0.,t-alley.fountain.age))


func pull(panel: int, stroke: Vector2, bead := false) -> void:
	var p: Vector2 = alley.fountain.centres[panel] if bead else POINTS[panel]
	alley.press(p)
	check(alley.hold==panel,"Wrong sheet touched %d"%panel)
	alley.drag(p+stroke)
	wait_alley(.17)
	alley.release(p+stroke)
	check(alley.wave_result==0,"A spray changed the journey's water")


func check_alley() -> void:
	alley = Alley.new()
	root.add_child(alley)
	alley.set_process(false)
	alley.discovery.connect(earned.append)
	alley.start_reward()
	wait_alley(.7)
	var pod := alley.fountain
	check(alley.phase==Alley.Phase.POD and alley.ocean.calves.size()==5,"Missing whale family")
	alley.press(Vector2(779,859))
	alley.release(Vector2(779,859))
	alley.press(POINTS[1])
	alley.drag(POINTS[1]+Vector2(53,-119))
	alley._cancel()
	alley.release(POINTS[1])
	check(pod.order.is_empty(),"A cancelled gesture or missed sheet counted")
	pull(0,Vector2.ZERO,true)
	wait_alley(.32)
	var slow: float = pod._speed[0]
	check(pod.jets[0].visible and pod.jets[3].visible and not pod.jets[1].visible,"A single bead missed the two calves")
	pull(0,Vector2(75,-156))
	wait_alley(.38)
	check(pod._speed[0]>slow and pod._wind[0]>.3 and pod.order==[0],"Stroke height, drift or duplicate count failed")
	check(pod._filled.x>.99 and pod._filled.y==.0,"A waiting bead lost its warmth")
	await snap("whales-breath")
	wait_alley(2.34)
	check(not pod.jets[0].visible and not pod.jets[3].visible,"A breath never fell")
	pull(2,Vector2(-100,-136))
	wait_alley(.61)
	check(not pod.showing and pod.order==[0,2],"Two sheets started the full chorus")
	await snap("whales-two")
	pull(1,Vector2(-10,-133))
	check(pod.showing and pod.answered==[0,2,1] and pod.turns==1,"Wrong pod response")
	check(alley.sound.piano.stream==alley.sound.PERFORMANCES[&"pod_show"][0],"Pod soundtrack missing")
	until_chorus(.35)
	check(not pod.jets[5].visible,"The mother answered before the first accent")
	until_chorus(.49)
	check(pod.jets[5].visible,"The mother missed the first accent")
	var first: float = pod._at[5]
	until_chorus(1.09)
	await snap("whales-mother")
	until_chorus(1.88)
	check(pod.level>.97 and pod.bow.visible,"No rainbow in the mist")
	await snap("whales-rainbow")
	alley.press(POINTS[2])
	alley.drag(POINTS[2]+Vector2(-184,26))
	wait_alley(.27)
	check(pod.gust<-.65,"Wind did not turn with the finger")
	alley.release(POINTS[2]+Vector2(-184,26))
	check(pod.turns==1 and pod.order.is_empty(),"Steering retriggered the pod")
	until_chorus(2.81)
	check(absf(pod._at[5]-first-2.33)<.04,"Mother missed the second accent")
	until_chorus(3.66)
	for i in 6:
		var jet: MeshInstance3D = pod.jets[i]
		var base := Vector2(jet.position.x,-jet.position.y)*100.
		check(jet.visible and base.distance_to(alley.ocean.spout(i))<.25,"Breath detached from whale %d"%i)
	await snap("whales-finale")
	until_chorus(4.39)
	await snap("whales-falling")
	until_chorus(5.16)
	wait_alley(.66)
	check(not pod.showing and not pod.bow.visible and not alley.hud.done,"Pod failed to settle")
	for jet: MeshInstance3D in pod.jets:
		check(not jet.visible,"Jet persisted into replay")
	for i in 3:
		var start: Vector2 = POINTS[i]
		alley.press(start)
		alley.drag(start+Vector2(270.-270.*i,-365.))
		wait_alley(.43)
		var vent := alley.ocean.spout(i)
		var sheet: Node3D = alley.sheets[i]
		var left: Vector2 = sheet.point(Vector2.ZERO)
		var right: Vector2 = sheet.point(Vector2.RIGHT)
		var u := clampf(inverse_lerp(left.x,right.x,vent.x),.0,1.)
		check(vent.y>sheet.point(Vector2(u,.0)).y+35.,"Calf rose above the cotton")
		if i==2:
			await snap("whales-updraft")
		alley._cancel()
		wait_alley(.31)
	alley.sound.set_muted(true)
	for i in [1,2,0]:
		pull(i,Vector2.ZERO,true)
	check(pod.turns==2 and pod.answered==[1,2,0],"Second pod order missing")
	wait_alley(1.9)
	alley._cancel()
	check(not pod.showing and not pod.bow.visible and not alley.sound._performing,"Interrupted pod score survived")
	alley.sound.set_muted(false)
	alley.enter_room(true)
	check(not alley.rewarding and not pod.visible and not alley.ocean.calves[0].visible,"Pod leaked to cover")
	alley.queue_free()


func run() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	await process_frame
	await check_street()
	await process_frame
	await check_alley()
	await process_frame
	check(earned.is_empty(),"Reward granted ordinary stitches")
	await create_timer(.39).timeout
	print("Outdoor shows | ",root.size," | ",checks," checks | ",errors," failures")
	quit(1 if errors else 0)
