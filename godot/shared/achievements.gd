extends RefCounted
## Permanent stitches are independent of the current journey and its drawings.
signal changed
signal earned_now(id: int)
const NAMES := [
	"车轮里的海","会飞的雨棚","麻雀踏浪","橘子出海了",
	"翻过屋顶","从袖口出发","还有一条呢","一针一帆",
	"汤里的火山","葱花群岛","灯塔认得纸船","它自己游来了",
	"三封来信","楼里还有谁","五毛一根","还记得这串号码",
	"布下还有海","同一阵风","她多敲了一下","外婆都收好了","它认得你的手","还有一点光"
]
const HINTS := [
	"车铃底下，有一圈细细的光","修车摊的绿白棚沿在动","电线上，有人在等风","试试水果摊最外面那一箱",
	"小手帕也能盛下天空","看看衣领和袖口之间","等一等，左边有条小尾巴","「风还在吹」时向上抖左布，拖船到中间松手，再拖向右布",
	"绕岛时，朝冒热气的地方去","顺着漂在水上的小绿圈走","让港里有船，也让岸上有光","停在小红鱼身边，别急着拉",
	"台阶旁的三户人家都来信了","玻璃、木头和风，听听谁会回答",
	"从百合花旁探出头，回到旧日街口","翻到那一年，听听红色的电话",
	"躲进布下，碰一碰船和海螺","留意外婆什么时候抬手",
	"把四楼敲出的节奏带上楼，听完外婆在床沿的回应","五楼画画或量身高，补好鱼尾后看看床头画","二楼救鱼，三楼带它上船，六楼补好红尾等它回来","和外婆叠好床单，送浪下楼，等猫爪接住光"
]
const GROUPS := [[],[0,1,2,3],[4,5,6,7],[8,9,10,11],[12,13],[14,15],[16,17],[18,19,20,21]]
const REWARDS := ["","整条街都起风了","鲸落满巷","一桌子的海","楼道音乐会","2006 年的夏天","再玩一会儿","外婆的夏天"]
var earned: Dictionary = {}
## Each floor is marked when its entrance opens, before the camera moves.
var visited: Dictionary = {}
var unread: Dictionary = {}
var extras := preload("res://shared/exploration.gd").new()
signal extras_changed
var _last_extras := ""
var keeps := 0
var _web: JavaScriptObject
var _poll := 0.
var _persistent := false
const FILE := "user://summer_stitches.cfg"
const COUNT := 22


func _init() -> void:
	extras.recorded.connect(_save_extras)


func _read_extras() -> void:
	var data: String = _web.readExtras()
	if data==_last_extras:
		return
	_last_extras = data
	var values = JSON.parse_string(data)
	if values is Dictionary and extras.merge(values):
		extras_changed.emit()


func restore() -> void:
	if OS.has_feature("web"):
		_web = JavaScriptBridge.get_interface("SeaNeedle")
		if _web:
			merge(int(_web.read()))
			_read_extras()
	elif DisplayServer.get_name()!="headless" and "--script" not in OS.get_cmdline_args():
		_persistent = true
		var file := ConfigFile.new()
		if file.load(FILE)==OK:
			extras.merge(file.get_value("stitches","extras",{}))
			merge(int(file.get_value("stitches","progress",0)))


func poll(dt: float) -> void:
	if _web:
		_poll -= dt
		if _poll<=0.:
			_poll = 1.25
			merge(int(_web.read()))
			_read_extras()


func mode() -> String:
	if _web:
		return _web.mode()
	return "本机收藏" if _persistent else ""


func packed() -> int:
	var value := keeps<<28
	for key: int in earned:
		value |= 1<<key
	for floor_no: int in visited:
		value |= 1<<(21+floor_no)
	return value


func merge(value: int) -> void:
	if value<=0 or value>=1<<30 or (value&~packed())==0:
		return
	for id in COUNT:
		if value & (1<<id):
			earned[id] = true
	for floor_no in range(1,7):
		if value & (1<<(21+floor_no)):
			visited[floor_no] = true
	keeps |= (value>>28)&3
	if keeps==3 and not earned.has(16):
		unlock(16)
	else:
		changed.emit()


func _save_local() -> void:
	var file := ConfigFile.new()
	file.set_value("stitches","progress",packed())
	file.set_value("stitches","extras",extras.stats)
	if file.save(FILE)!=OK:
		_persistent = false


func _save_extras() -> void:
	if _web:
		_web.addExtras(JSON.stringify(extras.stats))
	elif _persistent:
		_save_local()
	extras_changed.emit()


func _save() -> void:
	if _web:
		_web.add(packed())
	elif _persistent:
		_save_local()
	changed.emit()


func visit(floor_no: int) -> void:
	if floor_no>=1 and floor_no<=6 and not visited.has(floor_no):
		visited[floor_no] = true
		_save()


func highest_floor() -> int:
	if earned.size()==COUNT:
		return 6
	for floor_no in range(6,1,-1):
		if visited.has(floor_no):
			return floor_no
	return 1


func can_enter(page: int) -> bool:
	return page>=1 and page<=highest_floor()


func unlock(id: int) -> void:
	if id<0 or id>=COUNT or earned.has(id):
		return
	earned[id] = true
	unread[id] = true
	_save()
	earned_now.emit(id)


func touch_keepsake(kind: int) -> void:
	if (keeps&kind)!=0:
		return
	keeps |= kind
	if keeps==3:
		unlock(16)
	else:
		_save()


func total(page: int) -> int:
	var amount := 0
	for id in GROUPS[page]:
		amount += int(earned.has(id))
	return amount


func available(page: int) -> bool:
	if page==7:
		return earned.size()==COUNT
	return can_enter(page) and total(page)==GROUPS[page].size()


func opened(page: int) -> void:
	for id in GROUPS[page]:
		unread.erase(id)
