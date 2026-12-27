extends RefCounted
## A separate sampler of optional discoveries. Values only grow. A counter
## bucket belongs to one play session so concurrent visits can be merged.
signal recorded
signal earned_now(id: int)
const FIRST := 25
const COUNT := 16
const HEADINGS := ["看海","街巷","家常","足迹"]
const NAMES := [
	"风把布掀开","一直到海边","听完一阵潮","两次出发",
	"猫记住了我","六把小琴键","夹住三阵风","风铃和小鱼",
	"开饭以前","楼梯在唱歌","夏天的颜色","外婆的针线篮",
	"多看一眼","闲不住的手","口袋装满了","挨家挨户"
]
# An unfinished motif is a memory in the making. Give it a scent,
# a sound or a question until its thread is complete.
const WHISPERS := [
	"风从哪儿来","屋顶那一边","潮汐有信","又见那片蓝",
	"慢慢熟了","铁皮小调","一绳子的风","巷子里的悄悄话",
	"开饭以前","回声拐了弯","纸上的夏天","外婆的午后",
	"等一等","指尖留声","口袋里的宝贝","一路有邻居"
]
const HINTS := [
	"白布背后，有一条蓝色的小路。",
	"最后一排瓦片，也想看看海。",
	"浪退下去以后，还有下一阵。",
	"风认得来路，海认得归人。",
	"有个小家伙，见面越多越亲。",
	"一排冷冰冰的家伙，各有各的嗓门。",
	"它们咬住了布角，也咬住了风。",
	"竹子响的时候，谁在布上摆尾巴？",
	"饭还没好，桌上已经热闹起来了。",
	"一声绕了个圈，叮当和咚咚碰了面。",
	"笔筒里的夏天，哪会只有一种颜色。",
	"风里有瓜甜，也有缝衣裳的味道。",
	"有些招呼，来得慢半拍。",
	"这双手呀，好像一刻也闲不住。",
	"每样都舍不得落下，口袋还装得下吗？",
	"这一栋楼，谁还没跟你打过招呼？"
]
const NOTES := [
	"风一掀被角，巷子尽头亮了。","屋顶落在身后，眼前只剩海。","一阵潮来，一阵潮去。","同一片海，走了两趟。",
	"它把脑袋又往手里拱了拱。","修车摊也有一架小琴。","三枚小夹子，各藏了一阵风。","风铃一响，鱼尾就动了。",
	"等饭的工夫，厨房热闹起来了。","风和回声，沿着银线往上走。","那年夏天有了颜色。","风吹过线轴，西瓜还凉着。",
	"停一停，原来它们也在看你。","指尖攒下三十声招呼。","十二件小事，都装进了口袋。","走到哪层，都有老朋友。"
]
const GOALS := [1,1,1,2,3,6,3,2,3,3,3,3,3,30,12,6]
var stats := {}
var earned := {}
var unread := {}
var _counts := PackedInt32Array()
var _session := "%08x%08x"%[randi(),randi()]


func _init() -> void:
	_counts.resize(COUNT)


func amount(id: int) -> int:
	return _counts[id-FIRST]


func total(group: int) -> int:
	var count := 0
	for i in 4:
		count += int(earned.has(FIRST+group*4+i))
	return count


func _recount(local: bool) -> void:
	var found := PackedInt32Array()
	found.resize(COUNT)
	var floors := {}
	for key: String in stats:
		var n: int = stats[key]
		if key.begins_with("sea"):
			if key=="sea0" or key=="sea2":
				found[0] = 1
				found[3] += 1
			elif key=="seaend":
				found[1] = 1
			elif key=="seatime":
				found[2] = 1
		elif key.begins_with("pets."):
			found[4] += n
		elif key.begins_with("taps."):
			found[13] += n
		else:
			floors[key.left(1)] = true
			found[14] += 1
			if n==2: found[12] += 1
			if key.begins_with("1.spanner"): found[5] += 1
			if key.begins_with("2.peg"): found[6] += 1
			if key in ["2.chime","2.embroidery"]: found[7] += 1
			if key.begins_with("3."): found[8] += 1
			if key in ["4.spiral","4.chime","4.pipe"]: found[9] += 1
			if key.begins_with("5.pencil"): found[10] += 1
			if key in ["6.fan","6.melon","6.bobbins"]: found[11] += 1
	found[15] = floors.size()
	for i in COUNT:
		_counts[i] = mini(GOALS[i],found[i])
		if _counts[i]==GOALS[i] and not earned.has(i+FIRST):
			earned[i+FIRST] = true
			if local:
				unread[i+FIRST] = true
				earned_now.emit(i+FIRST)


func merge(incoming: Dictionary, local := false) -> bool:
	var changed := false
	for key: String in incoming:
		var value := int(incoming[key])
		if value>int(stats.get(key,0)):
			stats[key] = value
			changed = true
	if changed:
		_recount(local)
		if local:
			recorded.emit()
	return changed


func sea(floor_no: int, milestone: int) -> void:
	if floor_no not in [0,2] or milestone<0 or milestone>2:
		return
	var key: String = ["sea"+str(floor_no),"seaend","seatime"][milestone]
	merge({key:1},true)


func touch(floor_no: int, item: StringName, lingered: bool) -> void:
	if floor_no<1 or floor_no>6 or item==&"":
		return
	var key := str(floor_no)+"."+String(item)
	var add := {key:2 if lingered else 1}
	if _counts[13]<GOALS[13]:
		var taps := "taps."+_session
		add[taps] = int(stats.get(taps,0))+1
	if key=="1.cat" and not lingered and _counts[4]<GOALS[4]:
		var pets := "pets."+_session
		add[pets] = int(stats.get(pets,0))+1
	merge(add,true)
