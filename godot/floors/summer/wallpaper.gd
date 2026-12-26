extends RefCounted

# Both sides share a paper coordinate. Closing all four edges keeps the thin
# cut visible in profile, including the hand-torn leading edge.
const Surface := preload("res://world/details/surface.gd")
const WIDTH := 96
const HEIGHT := 236


static func roll() -> ArrayMesh:
	var g := Surface.new()
	var stride := WIDTH + 1
	var layer := stride*(HEIGHT+1)
	for side in 2:
		for j in HEIGHT+1:
			for i in WIDTH+1:
				var uv := Vector2(float(i)/WIDTH,float(j)/HEIGHT)
				var start := g.vertices.size()
				g.vertex(Vector3(uv.x-.5,.5-uv.y,0),Vector3.BACK,Color.WHITE,uv,Vector2(side,0))
				if i and j:
					if side == 0:
						g.quad(start-stride-1,start-stride,start,start-1)
					else:
						g.quad(start-stride-1,start-1,start,start-stride)
				if side==1:
					if i and j in [0,HEIGHT]:
						g.quad(start-layer-1,start-1,start,start-layer)
					if j and i in [0,WIDTH]:
						g.quad(start-stride-layer,start-layer,start,start-stride)
	return g.bake()
