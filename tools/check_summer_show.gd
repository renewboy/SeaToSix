extends SceneTree
## Play the street and bedroom rewards directly, including real projected
## targets, retreats, interrupted throws, second visits and the ordinary rooms.
const Summer := preload("res://floors/summer/summer.gd")
const Home := preload("res://floors/home/home.gd")
const FIELD := Rect2(0,0,1600,900)
var errors := 0
var actions := 0
var history := {"route":"fruit","rhythm":[.29,.36],"passages":{1:{"crest":.63}}}
var archive := history.duplicate(true)


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if ok:
		return
	errors += 1
	push_error(message)


func play(actor: Node, p: Vector2, delta: Vector2) -> void:
	actions += 1
	actor.press(p)
	for i in 6:
		actor.drag(p+delta*(i+1)/6.)
		actor.advance(1./30.)
	actor.release(p+delta)
	actor.advance(.1)


func fly(actor: Summer) -> void:
	actor.enter_room(history)
	actor.start_reward()
	var walk = actor.walk
	var school = walk.school
	check(not walk.child and school!=null and school.flying==0,"Street reward was not reset")
	if not school:
		return
	play(actor,walk.point(walk.BIKE),Vector2(120,0))
	actor.advance(4.)
	check(walk.rang and school.flying==3,"The bell did not lift the first school")
	var fish: Vector2 = school.centre(0)
	check(FIELD.has_point(fish),"First bridle out of reach")
	actor.press(fish)
	check(school.selected==0,"Did not catch the main kite")
	var stop: float = school.age
	var tug := Vector2(-152,73)
	actor.drag(fish+tug)
	actor.advance(.39)
	check(school.centre(0).distance_to(fish)>77.,"The bridle ignored the pull")
	actor.drag(fish)
	actor.advance(.38)
	check(school.centre(0).distance_to(fish)<4. and is_equal_approx(stop,school.age),"The player could not unwind the line")
	actor.cancel()
	check(school.selected==-1 and walk.picked==-1,"Touch remained on a kite")
	play(actor,school.centre(0),Vector2(33,267))
	actor.advance(3.4)
	check(school.age<0. and school.flying==0 and not school.flyers[0].visible,"The lines did not reel in")
	var flavour: Vector2 = actor.at(actor.tokens.below.treats[2].to_global(Vector3.UP*.188))
	play(actor,flavour,Vector2.UP*114.)
	actor.advance(.91)
	check(walk.sold and actor.tokens.below.ice.visible,"Missing ice pop")
	var wind: float = school._direction
	play(actor,walk.point(walk.MAT),Vector2.DOWN*38.)
	check(is_equal_approx(wind,-school._direction),"The bamboo mat did not turn the wind")
	play(actor,walk.point(walk.SHEET),Vector2.UP*139.)
	actor.advance(3.7)
	check(school.flying==school.FLYERS and school.flavour==2,"The ice and the sheet did not launch the chosen fish")
	for k in school.flying:
		var span: Vector3 = school._ties[k].get_shader_parameter("span")
		var tie: Vector3 = school.flyers[k].transform*school.BRIDLE
		check(school._cords[k].visible and (school._cords[k].position+span).distance_to(tie)<.001,"A bridle missed its knot")
	play(actor,school.centre(0),Vector2(157,-64))
	check(school._moving==0 and school._loop>0.,"No turn on release")
	actor.advance(11.)
	check(school.flying==0 and walk.climbing<0. and not actor.completed,"Street reward changed chapters")
	play(actor,Vector2(965,765),Vector2(-179,0))
	check(walk.gaze.x>1.,"No free exploration after landing")
	actor.enter_room(history)
	actor.start_reward()
	check(actor.walk.school.flying==0 and not actor.walk.sold,"Replay retained a flight")
	actor.enter_room(history)
	actor.start_childhood()
	check(actor.walk.child and not actor.walk.school,"A reel appeared in the childhood story")
	actor.enter_room(history)
	check(not actor.rewarding and not actor.walk,"A kite remained on the time wall")


func sea(actor: Home) -> void:
	actor.enter_room(history)
	actor.start_reward()
	var lamps := actor.lanterns
	check(actor.phase==actor.FOLD and not actor.childhood and not lamps.visible,"Bedroom reward opened in the wrong pose")
	play(actor,actor.hem_point(0),Vector2.UP*77.)
	actor.advance(.86)
	check(lamps.count==2 and actor.skiff.visible and not lamps.matched,"A gentle throw should lift a boat and a pair of lanterns")
	actor.advance(1.)
	play(actor,actor.hem_point(1),Vector2.UP*194.)
	actor.advance(.95)
	check(actor.swimmers._whale.visible and lamps.exchange and lamps.count==6,"The other hand did not bring the whale and school")
	actor.advance(7.)
	var wait := fposmod(1.03-actor.since,actor.LIFT_PERIOD)
	actor.advance(wait)
	play(actor,actor.hem_point(0),Vector2.UP*195.)
	actor.advance(3.6)
	check(lamps.matched and lamps.count==9 and lamps.swell>.9 and lamps._dusk>.89,"The paired wave did not fill the room")
	var face := actor.at(actor.grandma.face_center)
	for i in lamps.count:
		check(FIELD.has_point(lamps.bead(i)),"A lantern was out of reach")
		check(lamps.bead(i).distance_to(face)>98.,"A lantern covered the portrait")
	var p := lamps.bead(0)
	actor.press(p)
	actor.drag(p+Vector2(-67,97))
	var age := lamps._time
	actor.advance(.53)
	check(lamps.selected==0 and is_equal_approx(age,lamps._time),"A held lantern moved on")
	actor.cancel()
	check(lamps.selected<0 and not actor.carrying_water() and lamps.returned==0,"Cancel passed a light")
	actor.advance(.22)
	p = lamps.bead(0)
	play(actor,p,actor.receive_point(0)-p)
	actor.advance(.42)
	check(lamps.returned==1 and lamps.reply()>.23,"Grandmother did not answer the offered light")
	actor.advance(8.)
	check(not lamps.visible and lamps.count==0,"The school did not recede")
	play(actor,lamps.stitch(0),Vector2.ZERO)
	check(lamps.visible and lamps.count==2,"Embroidered fish did not lift from the sheet")
	play(actor,actor.hem_point(0),Vector2(471,0))
	check(not actor.gathered and not actor.completed and actor.phase==actor.FOLD,"Playing ended the room")
	actor.enter_room(history)
	actor.start_reward()
	check(actor.lanterns.count==0 and actor.lanterns.returned==0,"The lanterns survived replay")
	actor.enter_room(history)
	actor.prepare_childhood()
	check(actor.childhood and not actor.lanterns,"The lanterns leaked into the childhood story")
	actor.enter_room(history)
	check(not actor.free_play and not actor.lanterns,"The lanterns leaked into the main story")


func run() -> void:
	var street := Summer.new()
	root.add_child(street)
	street.set_process(false)
	street.sound.set_muted(true)
	var room := Home.new()
	root.add_child(room)
	room.set_process(false)
	room.sound.set_muted(true)
	for frame in [Vector2(1600,900),Vector2(2080,900),Vector2(1600,1320)]:
		street.lens.fit(frame)
		room.lens.fit(frame)
		var before := errors
		fly(street)
		sea(room)
		check(history==archive,"A reward modified the route")
		print("Summer shows | ", frame, " | ", errors-before, " failures")
		await process_frame
	street.queue_free()
	room.queue_free()
	await process_frame
	await create_timer(.52).timeout
	print("Summer shows | ",actions," gestures | ",errors," failures")
	quit(int(errors>0))
