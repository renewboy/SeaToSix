extends MeshInstance3D

# One mesh contains the turned pieces, rolled rim, hollow swan neck, bail,
# brackets and the little tea board resting across the balcony corner.
enum { ENAMEL, GILT, RIM, KNOB, INSIDE, GRIP, BRASS, BOARD, TRIM, LID }
const ORIGIN := Vector3(-4.30, 10.684, -40.47)
const MODEL_SIZE := 0.86
const TURN := 0.56
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK

var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _finish := PackedVector2Array()
var _indices := PackedInt32Array()


func build() -> void:
	position = ORIGIN
	_body()
	_spout()
	_handle()
	_board()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _finish
	arrays[Mesh.ARRAY_INDEX] = _indices
	var form := ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = form
	var ceramic := ShaderMaterial.new()
	ceramic.shader = preload("res://world/architecture/enamel.gdshader")
	ceramic.set_shader_parameter("wood", preload("res://materials/wood_table_001_diff_1k.jpg"))
	ceramic.set_shader_parameter("bump", preload("res://materials/wood_table_001_nor_gl_1k.jpg"))
	material_override = ceramic
	_positions = PackedVector3Array()
	_normals = PackedVector3Array()
	_finish = PackedVector2Array()
	_indices = PackedInt32Array()


func _body() -> void:
	# Each pair is a radius and its elevation in the turned profile.
	_lathe([0.0,0.0, 0.123,0.0, 0.139,0.006, 0.141,0.015, 0.138,0.024],RIM)
	_lathe([0.137,0.013, 0.15,0.021, 0.164,0.036, 0.172,0.058,
		0.177,0.096, 0.177,0.136, 0.173,0.171, 0.164,0.193,
		0.149,0.212, 0.130,0.225, 0.112,0.232, 0.109,0.239,
		0.109,0.247, 0.104,0.25, 0.098,0.245, 0.098,0.212], ENAMEL)
	_lathe([0.107,0.235, 0.113,0.237, 0.114,0.242, 0.113,0.245,
		0.107,0.247, 0.099,0.244],RIM)
	_lathe([0.096,0.238, 0.115,0.246, 0.115,0.25, 0.102,0.251],INSIDE)
	_lathe([0.110,0.248, 0.121,0.25, 0.122,0.254, 0.12,0.258, 0.108,0.26],GILT)
	_lathe([0.117,0.255, 0.114,0.26, 0.104,0.265, 0.089,0.276,
		0.074,0.282, 0.041,0.288, 0.038,0.284, 0.0,0.281],LID)
	_lathe([0.036,0.285, 0.04,0.288, 0.032,0.294, 0.021,0.296],BRASS,30)
	_lathe([0.021,0.293, 0.019,0.302, 0.022,0.304, 0.031,0.307, 0.033,0.312, 0.032,0.317,
		0.029,0.321, 0.025,0.324, 0.018,0.326, 0.0,0.327],KNOB,30)


func _lathe(pairs: Array, finish: int, count := 48) -> void:
	var start := _positions.size()
	var profile := PackedVector2Array()
	for i in range(0, pairs.size(), 2):
		profile.append(Vector2(pairs[i], pairs[i+1]))
	for j in profile.size():
		var d := (profile[mini(j+1,profile.size()-1)] - profile[maxi(j-1,0)]).normalized()
		for i in count:
			var a := TAU * i / count
			var radial := X*cos(a) + Z*sin(a)
			_vertex(radial*profile[j].x + U*profile[j].y, radial*d.y - U*d.x, finish)
		if j > 0:
			_join(start + count * (j - 1), count)


func _spout() -> void:
	var p := PackedVector3Array()
	var radius := PackedFloat32Array()
	var liner := PackedFloat32Array()
	var a := Vector3(-0.123, 0.081, 0.013)
	var b := Vector3(-0.284, 0.105, 0.015)
	var c := Vector3(-0.207, 0.251, 0.021)
	var d := Vector3(-0.32, 0.291, 0.037)
	for i in 25:
		var t := i / 24.0
		p.append(a.bezier_interpolate(b, c, d, t))
		var r := 0.027 + 0.035 * pow(1.0-t, 2.6) + 0.0045*smoothstep(0.82,1.0,t)
		radius.append(r)
		liner.append(r-0.0037)
	_sweep(p,radius,Z,LID,20)
	_sweep(p,liner,Z,INSIDE,20,true)
	var tip := (d-c).normalized()
	_sweep([d-tip*0.008,d-tip*0.004,d,d+tip*0.003,d+tip*0.004],
		[0.031,0.034,0.0345,0.032,0.028],Z,RIM,24)
	_sweep([d+tip*0.004,d],[0.028,0.0274],Z,INSIDE,24,true)
	var base := p[4]
	var axis := (p[5]-p[3]).normalized()
	_sweep([base-axis*0.009,base,base+axis*0.005],
		[radius[4]+0.004,radius[4]+0.002,radius[4]],Z,LID,24)


func _handle() -> void:
	# The steel bail rotates on pins, and disappears into the two brass ferrules.
	for side in [-1.0,1.0]:
		var ear := Vector3(side*0.14,0.242,-0.031)
		var mount := Vector3(side*0.146,0.196,-0.031)
		_sweep([mount,ear,ear+U*0.017],[0.021,0.017,0.009],Z,GILT,14)
		_sweep([ear-Z*0.024,ear+Z*0.022,ear+Z*0.025],[0.01,0.013,0.008],U,RIM,14)
		_sweep([ear+Z*0.024,ear+Z*0.028,ear+Z*0.03],[0.008,0.008,0.0],U,BRASS,14)
	var arch := PackedVector3Array()
	var grip := PackedVector3Array()
	var gauge := PackedFloat32Array()
	var sleeve := PackedFloat32Array()
	for j in 41:
		var a := j * PI / 40.0
		var p := Vector3(cos(a)*0.141, 0.243 + 0.212*sin(a), -0.044-0.032*sin(a))
		arch.append(p)
		gauge.append(0.0064)
		if j >= 9 and j <= 31:
			grip.append(p)
			sleeve.append(0.014 + 0.005*sin(a))
	_sweep(arch,gauge,Z,RIM,12)
	_sweep(grip,sleeve,Z,GRIP,16)
	for j in [9,31]:
		_sweep([arch[j-1],arch[j],arch[j+1]],[0.009,0.021,0.009],Z,BRASS,16)


func _sweep(path, radii, up: Vector3, finish: int, count: int, inside := false) -> void:
	var start := _positions.size()
	for j in path.size():
		var lo := maxi(0,j-1)
		var hi := mini(j+1,path.size()-1)
		var axis: Vector3 = path[hi] - path[lo]
		var slope: float = (radii[hi] - radii[lo]) / axis.length()
		axis = axis.normalized()
		var u := axis.cross(up).normalized()
		var v := u.cross(axis)
		for i in count:
			var angle := TAU * i / count
			var radial := u * cos(angle) + v * sin(angle)
			var n := (radial - axis*slope).normalized()
			_vertex(path[j] + radial*radii[j], -n if inside else n, finish)
		if j > 0:
			_join(start + count*(j-1), count)


func _vertex(p: Vector3, normal: Vector3, finish: int) -> void:
	var board := finish == BOARD or finish == TRIM
	_positions.append(p if board else p.rotated(U,TURN) * MODEL_SIZE)
	_normals.append(normal if board else normal.rotated(U,TURN))
	_finish.append(Vector2(finish,0))


func _join(start: int, count: int) -> void:
	for j in count:
		var a := start+j
		var b := start+((j+1)%count)
		var c := b+count
		var d := a+count
		var cross := (_positions[b]-_positions[a]).cross(_positions[d]-_positions[a])
		if cross.dot(_normals[a]) < 0:
			_indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
		else:
			_indices.append_array(PackedInt32Array([a,d,c,a,c,b]))


func _board() -> void:
	# A bevelled wooden tray spans the two legs of the corner balustrade.
	var dims := Vector2(0.357,0.281)
	var base := _positions.size()
	for f in [[-0.054,0.016],[-0.049,0.0],[-0.006,0.0],[0.0,0.008]]:
		var ring := PackedVector3Array()
		for i in 4:
			var center := Vector3(dims.x-0.024,0,dims.y-0.024)
			center.x *= 1.0 if i in [0,3] else -1.0
			center.z *= 1.0 if i in [0,1] else -1.0
			for j in 5:
				var angle := (i+j/4.0)*0.5*PI
				ring.append(center + U*f[0] + (X*cos(angle)+Z*sin(angle))*(0.024-f[1]))
		var top: bool = f[0] == 0.0
		var start := _positions.size()
		for j in ring.size():
			var normal := (ring[(j+1)%20]-ring[(j+19)%20]).cross(U).normalized()
			_vertex(ring[j],-normal,TRIM)
		if f[0] > -0.054:
			_join(start-20,20)
		if top:
			for p in ring:
				_vertex(p,U,BOARD)
			for j in range(1,19):
				_indices.append_array(PackedInt32Array([start+20,start+20+j,start+21+j]))
	var underside := _positions.size()
	for i in 20:
		_vertex(_positions[base+i],-U,TRIM)
	for j in range(1,19):
		_indices.append_array(PackedInt32Array([underside,underside+j+1,underside+j]))
