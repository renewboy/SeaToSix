extends Node3D
## A split-bamboo shade on the old side of the window. Each strip keeps
## its pitch as it winds onto the spindle above the disappearing grille.
const Craft := preload("res://world/details/quay_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const COUNT := 57
const PITCH := .0195
const HANDLE := Vector3(.278,-.071,.059)
const BRASS := Color("d19843")
const INDIGO := Color("235658")
const RED := Color("ac3a2f")
var rows := MultiMesh.new()
var end := Node3D.new()
var roll := Node3D.new()
var pull := 0.
var old_pull := 0.
var last := -10.
var installed := -1.


func build(stage: Node) -> void:
	position = Vector3(.616,2.292,.291)
	var fittings := Craft.new()
	fittings.rod(-X*.472,X*.472,.026,INDIGO,28,-1.,true)
	for s in [-1.,1.]:
		var hook: Vector3 = X*.451*s
		fittings.rod(hook,hook+Y*.177-Z*.192,.017,BRASS,16)
		fittings.disk(hook+Y*.177-Z*.192,Z,.039,.023,INDIGO,24)
		fittings.disk(hook,X*s,.068,.012,BRASS,30)
	stage.piece(self,fittings.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))
	var rod := Craft.new()
	rod.box(Vector3.ZERO,Vector3(.849,.0187,.005),Color("ecc27f"))
	rod.rod(-X*.423+Y*.007,X*.423+Y*.007,.0029,Color("be8844"),6)
	for j in 9:
		rod.box(X*((j-4)*.1)+Z*.0036,Vector3(.006,.020,.002),INDIGO if j%4==0 else Color("865932"))
	rows.transform_format = MultiMesh.TRANSFORM_3D
	rows.use_colors = true
	rows.mesh = rod.bake()
	rows.instance_count = COUNT
	var fabric := MultiMeshInstance3D.new()
	fabric.multimesh = rows
	fabric.material_override = stage.style("wood",Color.WHITE,.07)
	add_child(roll)
	roll.add_child(fabric)
	roll.add_child(end)
	var foot := Craft.new()
	foot.rod(-X*.43+Z*.059,X*.43+Z*.059,.014,INDIGO,16,-1.,true)
	foot.rod(HANDLE+Y*.022,HANDLE+Y*.074,.005,RED,12)
	foot.ring(HANDLE,Z,.029,.005,BRASS,TAU,.0,24)
	for i in 12:
		var q := Vector3(.013*sin(i*5.17),-.089,.012*cos(i*5.17))
		foot.rod(HANDLE-Y*.029,HANDLE-Y*.029+q,.0029,RED,7,.0016)
	stage.piece(end,foot.bake(),Vector3.ZERO,stage.style("metal",Color.WHITE))


func tip() -> Vector3:
	return end.to_global(HANDLE)


func pose(t: float, year: float, spare: float) -> void:
	var size := smoothstep(.47,.82,year)
	var sway := .022*sin(t*1.53)+.084*sin(11.*(t-last))*exp(-maxf(.0,t-last)*2.)
	roll.rotation.x = sway
	var reach := .038+size*.111+.904*pull*spare
	if absf(reach-installed)<.0001:
		return
	installed = reach
	end.position = -Y*reach
	for i in COUNT:
		var travel := reach-(i+.5)*PITCH
		var arc := maxf(.0,-travel)
		var radius := sqrt(.059*.059-.00235*arc)
		var theta := (.059-radius)/.001175
		var p := Vector3(0,-maxf(travel,.0)+radius*sin(theta),radius*cos(theta))
		rows.set_instance_transform(i,Transform3D(Basis(X,-theta),p))
		var tint := Color.WHITE.darkened(.064+.046*sin(i*32.1))
		if i in [1,3,38,40]:
			tint = RED
		rows.set_instance_color(i,tint)
