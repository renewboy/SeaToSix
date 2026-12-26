extends RefCounted

## One outdoor unit in wall coordinates. X is into the alley and Z follows the facade.
const Batch := preload("res://world/details/surface.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const RUBBER := Color("2c3035")
const STEEL := Color("707777")
const PAINT := Color("dedbcb")
const GRILLE := Color("bfbbb0")
const COPPER := Color("aa6846")
const BRACKET := Color("535759")
const THROAT := Vector3(0.428,0.0,0.118)

var g := Batch.new()


func bake(side: int) -> ArrayMesh:
	_frame()
	_blower()
	_guard()
	_mount()
	_pipes()
	if side > 0:
		for i in g.vertices.size():
			g.vertices[i].x = -g.vertices[i].x
			g.normals[i].x = -g.normals[i].x
		for i in range(0,g.indices.size(),3):
			var a := g.indices[i]
			g.indices[i] = g.indices[i+1]
			g.indices[i+1] = a
	return g.bake()


func _frame() -> void:
	# The fan looks into a recessed steel drum. Four folded flanges meet its mouth.
	g.box(Vector3(0.184,0,0),Vector3(0.214,0.563,0.82),Color("959a91"))
	g.box(Vector3(0.323,0,-0.274),Vector3(0.210,0.568,0.272),PAINT)
	g.box(Vector3(0.337,0,0.392),Vector3(0.182,0.562,0.036),PAINT)
	for s: float in [-1.0,1.0]:
		g.box(Vector3(0.251,s*0.271,0),Vector3(0.354,0.030,0.82),PAINT)
		g.box(Vector3(0.251,s*0.289,0),Vector3(0.371,0.020,0.833),PAINT.lightened(0.22))
	# Louvres wrap round the narrow side, with a recessed dark coil behind each blade.
	g.box(Vector3(0.258,0.012,0.411),Vector3(0.248,0.399,0.008),RUBBER)
	for offset: float in [-0.127,0.127]:
		g.box(Vector3(0.258+offset,0.012,0.424),Vector3(0.009,0.402,0.028),GRILLE)
	for i in 11:
		var at := Vector3(0.258,0.211-i*0.036,0.416)
		g.panel(at-X*0.122,at-X*0.122+Z*0.021-U*0.019,
				at+X*0.122+Z*0.021-U*0.019,at+X*0.122,GRILLE)
	var seam := Vector3(0.430,0,-0.153)
	g.box(seam,Vector3(0.004,0.538,0.006),STEEL)
	g.box(Vector3(0.431,0.158,-0.278),Vector3(0.009,0.086,0.175),Color("35636c"))
	for j in 3:
		var p := Vector3(0.438,0.178-0.019*j,-0.296)
		g.box(p,Vector3(0.006,0.008,0.078-0.013*j),PAINT)
	g.rod(Vector3(0.435,0.158,-0.227),Vector3(0.441,0.158,-0.227),0.024,Color("e6974c"),24,-1.0,true)
	for z: float in [-0.38,-0.172,0.381]:
		for y: float in [-0.243,0.243]:
			_bolt(Vector3(0.428,y,z),0.011)
	var serial := Vector3(0.431,-0.164,-0.283)
	g.box(serial,Vector3(0.008,0.1,0.132),Color("b0ada2"))
	for k in 4:
		g.box(serial+X*0.006+U*(0.028-k*0.018),Vector3(0.004,0.005,0.105),STEEL)


func _bolt(p: Vector3, radius: float) -> void:
	g.rod(p,p+X*0.006,radius,STEEL,7,-1.0,true)
	g.rod(p+X*0.006,p+X*0.012,radius*0.63,GRILLE,6,-1.0,true)


func _blower() -> void:
	var back := THROAT-X*0.130
	g.rod(back-X*0.009,back,0.25,Color("1d282b"),32,-1.0,true)
	for i in 64:
		var a := U.rotated(X,TAU*i/64.0)
		var b := U.rotated(X,TAU*(i+1)/64.0)
		var pa := THROAT + 0.232 * a
		var pb := THROAT + 0.232 * b
		var qa := THROAT + 0.256 * a / maxf(absf(a.y),absf(a.z))
		var qb := THROAT + 0.256 * b / maxf(absf(b.y),absf(b.z))
		g.panel(pa,pb,qb,qa,PAINT)
		g.panel(pa,pa-X*0.132,pb-X*0.132,pb,STEEL)
	# Five swept impeller blades, each twisted along its span.
	for blade in 5:
		var first := g.vertices.size()
		for k in 7:
			var r := k/6.0
			var theta := TAU*blade/5.0 + 0.70*r*r
			for j in 4:
				var u := j/3.0
				var angle := theta + (u-0.5)*(0.77+0.24*sin(PI*r))
				var radial := U.rotated(X,angle)
				var point := THROAT + radial*(0.033+0.188*r) - X*(0.088-u*0.041+0.010*r)
				var normal := (X + radial.cross(X)*(0.65-u) + radial*0.18).normalized()
				var color := Color("303738").lerp(Color("66777b"),u*0.77+0.19*r)
				g.vertex(point,normal,color,Vector2.ZERO,Vector2.RIGHT)
				if k > 0 and j > 0:
					var index := first+k*4+j
					g.quad(index-5,index-4,index,index-1)
	g.rod(back,THROAT-X*0.017,0.049,RUBBER,12,0.040,true)


func _guard() -> void:
	# Sweeping the wire continuously keeps the narrow hoops round in close views.
	for ring in 8:
		var r := 0.055 + ring*0.026
		var depth := 0.047 - 0.032 * pow(r/0.237,2.0)
		var wire := 0.0041 if ring < 7 else 0.0071
		var first := g.vertices.size()
		var segments := 44 if ring < 3 else 64
		for i in segments:
			var radial := U.rotated(X,TAU*i/segments)
			var center := THROAT+X*depth+radial*r
			for j in 6:
				var n := X*cos(TAU*j/6.0) + radial*sin(TAU*j/6.0)
				g.vertex(center+n*wire,n,GRILLE)
				var a := first+i*6+j
				var b := first+((i+1)%segments)*6+j
				var step := 1 if j < 5 else -5
				g.quad(a,b,b+step,a+step)
	for i in 8:
		var dir := U.rotated(X,TAU*i/8.0)
		var start := THROAT + dir*0.032 + X*0.043
		var middle := THROAT + dir*0.14 + X*0.033
		var outer := THROAT + dir*0.239 + X*0.014
		g.rod(start,middle,0.005,GRILLE,5)
		g.rod(middle,outer,0.005,GRILLE,5)
		g.rod(outer,outer-X*0.021,0.008,GRILLE,5)
	g.rod(THROAT-X*0.020,THROAT+X*0.054,0.040,PAINT,32,-1.0,true)


func _mount() -> void:
	for z: float in [-0.307,0.307]:
		var plate := Vector3(0.014,-0.535,z)
		g.box(plate,Vector3(0.032,0.502,0.077),BRACKET)
		g.box(Vector3(0.239,-0.357,z),Vector3(0.460,0.025,0.092),STEEL)
		g.box(Vector3(0.239,-0.378,z),Vector3(0.455,0.051,0.020),BRACKET)
		g.rod(Vector3(0.019,-0.705,z),Vector3(0.409,-0.375,z),0.033,BRACKET,4)
		_bolt(Vector3(0.030,-0.47,z),0.022)
		_bolt(Vector3(0.030,-0.75,z),0.022)
		for x: float in [0.129,0.379]:
			var foot := Vector3(x,-0.345,z)
			g.rod(foot,foot+U*0.047,0.034,RUBBER,8)
			g.rod(foot+U*0.034,foot+U*0.044,0.041,STEEL,8)


func _pipes() -> void:
	for i in 2:
		var inlet := Vector3(0.149+i*0.066,-0.218,0.404)
		var collar := inlet+Z*0.041
		g.rod(inlet,collar,0.026,COPPER,6,-1,true)
		var knee := collar + Z*0.020 - U*(0.127+0.074*i)
		g.rod(collar-Z*0.01,knee,0.014,COPPER,7)
		var wall := Vector3(0.0,knee.y-0.08,0.391)
		var last := knee
		for j in 6:
			var angle := (j+1)*PI/12.0
			var elbow := wall+X*(knee.x*cos(angle))+(U*0.08 + Z*(knee.z-wall.z))*(1.0-sin(angle))
			g.rod(last,elbow,0.016,Color("bdbca7"),7)
			last = elbow
		g.rod(wall-X*0.004,wall+X*0.027,0.029,STEEL,9,-1,true)
