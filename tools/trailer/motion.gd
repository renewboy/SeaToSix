extends "./take.gd"
# Sample moving cameras at the actual intermediate instants during exposure.
const TRACKS := {
	"shop":[["phone",11,159,149,2],["spray",335,412,78,4],["gate",416,497,82,2],["cycle",625,698,74,2]],
	"t2":[["rise",11,56,46,3]],
	"cloth":[["white",252,274,23,4],["join",275,390,116,1],["whale",530,609,80,1]],
	"t3":[["pan",30,109,48,5]],
	"table":[["spoon",211,251,41,4],["boat",303,357,55,4],["sun",834,953,94,3]],
	"spiral":[["curl",311,405,55,3]],
	"t5":[["door",14,85,44,4]],
	"t6":[["film",9,116,108,3]],
	"room":[["granny",172,349,178,1],["lift",420,466,47,1],["kid",467,568,102,1]]
}
var clock_sample := .0
var tracks: Array = []
var next := 0
class ScreenTest extends "res://journey.gd":
	func _abort() -> void:
		pass

func reel(name:String, intervals:Array = []) -> void:
	super.reel(name)
	tracks.clear()
	next = 0
	clock_sample = .0
	for shot in TRACKS.get(name,[]):
		var label: String = shot[0]
		if take!="all" and not label in take.split(","): continue
		var count: int = shot[4]
		for j in shot[3]:
			var fraction: float = float(j)/(shot[3]-1)
			var t := lerpf(shot[1],shot[2],fraction)
			var rate: float = float(shot[2]-shot[1])/(shot[3]-1)
			var shutter := minf(.68,rate*.37) if count>1 else .0
			for k in count:
				tracks.append([t-shutter*(1.-(k+.5)/count),label,count*j+k+1,fraction])

func sample_time(t: float, moving: bool) -> void:
	if t-clock_sample>.0000001:
		var step := DT*(t-clock_sample)
		if not moving:
			a._process(step)
		book._process(step)
	clock_sample=t

func move(moving:bool) -> void:
	f+=1
	var save_f := f
	var save_key := stage
	while next<tracks.size() and float(tracks[next][0])<=save_f+.000001:
		var take_now: Array = tracks[next]
		sample_time(take_now[0],moving)
		f=take_now[2]
		stage=take_now[1]
		if f==1:first=true
		if stage=="white":
			var u := smoothstep(.0,1.,take_now[3])
			var focus := Vector2(781,574).lerp(Vector2(800,450),u)
			var z := 1./lerpf(.186,1.,u)
			var lens: Camera3D = a.laundry.get_camera_3d()
			lens.position = Vector3(focus.x/100.,-focus.y/100.,20.)
			lens.size = 9./z
			a.scenery.stage.scale = Vector2(1600,900)/Vector2(a.scenery.view.size)*z
			a.scenery.stage.position = Vector2(800,450)-focus*z
		await capture()
		next+=1
		f=save_f
		stage=save_key
	sample_time(f,moving)

func frames(n:int) -> void:
	for j in n:
		await move(false)

func land(index:int, _ranges:Array=[]) -> bool:
	if book.number>0 and not book.screen.done:
		push_error("Incomplete "+stage)
		return false
	reel("t"+str(index))
	book.go(index)
	for j in 400:
		if book._shot:break
		book._process(DT)
		clean()
		await process_frame
	if not book._shot or not book._story_move:
		push_error("No shot "+str(index))
		return false
	var limit := ceili(book._shot.seconds*FPS)+2
	for j in limit:
		if not book.changing:break
		await move(true)
	a = book.chapter
	a.set_process(false)
	await process_frame
	return not book.changing and book.number==index

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	book = ScreenTest.new()
	root.add_child(book)
	book.set_process(false)
	book.set_process_input(false)
	a=book.chapter
	a.set_process(false)
	a.sound.set_muted(true)
	clean()
	await process_frame
	reel("cover")
	await frames(17)
	var sets := [tide,alley,supper,echo,summer,bedroom]
	for i in 6:
		if not await land(i+1):break
		await sets[i].call()
		note("END")
	while not tasks.is_empty():
		WorkerThreadPool.wait_for_task_completion(tasks.pop_front())
	book.queue_free()
	await process_frame
	OS.delay_msec(560)
	await process_frame
	print("END ROLL ",total)
	quit()
