extends "../motion.gd"

var test_run := false
var staged := false
var lantern
var lofted := false
var clock_last := .0

func slate(label: String, left: float, right: float, amount: int, samples: int = 1) -> void:
	if take!="all" and not label in take.split(","): return
	if test_run: samples=1
	for i in amount:
		var ratio := float(i)/(amount-1.)
		var at_time: float = lerpf(left,right,ratio)
		var rate: float = (right-left)/(amount-1.)
		for ss in samples:
			var delta := minf(.69,rate*.36)*(1.-(ss+.5)/samples) if samples>1 else 0.
			tracks.append([at_time-delta,label,samples*i+ss+1,ratio])

func reel(name: String, ranges: Array = []) -> void:
	super.reel(name,ranges)
	tracks.clear()
	match name:
		"table":
			slate("sun",834.,953.,94,3)
			slate("egg",954.2,1066.,85,3)
		"t4":
			slate("bowl",1.3,114.9,86,4)
		"spiral":
			if staged:
				a.enter_room(book.memory)
			slate("rail",182.,301.,120,1)
		"room":
			slate("catch",350.,393.,30,3)
			slate("lift",394.,536.,143,3)
			slate("concert",537.,594.,58,2)

func _initialize() -> void:
	test_run = "scout" in folder or "draft" in folder
	super._initialize()

func tap(hall: Node, id:int, n:int) -> void:
	var p: Vector2 = hall.point(id)
	hall.press(p)
	for i in 3: hall._process(DT)
	hall.release(p)
	for i in n-3: hall._process(DT)

func before_knocks(hall:Node) -> void:
	var p: Vector2 = hall.point(hall.NEAR)
	hall.press(p)
	for i in 12:
		hall.drag(p+Vector2.UP*189.*smoothstep(0.,12.,float(i+1)))
		hall._process(DT)
	hall.release(p+Vector2.UP*189.)
	for i in 62:hall._process(DT)
	tap(hall,hall.WINDOW,26)
	tap(hall,hall.PIPE,58)
	tap(hall,hall.DOOR,24)
	note("at the landing %.2f" %hall.clock)

func stairwell() -> void:
	var hall = book._next.actor
	var lens: Camera3D = hall.lens
	var keep := lens.global_transform
	var angle:float = lens.angle
	if not staged:
		staged=true
		before_knocks(hall)
	var u:float=book._age/book._shot.seconds
	var g = hall.gallery
	var lum := .046+.683*(1.-smoothstep(.57,.979,u))
	var t:float=hall.clock-1.31*(1.-u)
	g.winding=1.
	g.animate(t,.0,lum,1.5,.0,true,-1,.0,12.,false)
	lens.global_transform=keep.interpolate_with(lens.global_transform,smoothstep(.8,.98,u))
	lens.angle=angle
	lens.force_update_transform()

func sample_time(t:float,moving:bool) -> void:
	if t-clock_sample<.0000001: return
	super.sample_time(t,moving)
	if stage=="t4" and book._shot and "bowl" in take:
		stairwell()
	if stage=="room" and t>=394. and t<595. and "lift" in take:
		under_sheet(t)

func under_sheet(t:float) -> void:
	pass

func capture() -> void:
	if test_run and f%3!=1:
		return
	await super.capture()
