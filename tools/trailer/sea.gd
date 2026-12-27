extends "./inserts.gd"

func insert(tag: String, _n: int) -> void:
	if tag!="title": return
	reel(tag)
	for r in range(289):
		f = r+1
		var j := float(r+8)
		var u := (j if j<=192. else 192.+42.*(1.-exp(-(j-192.)/42.)))/227.
		var swing := 1.-pow(1.-u,5.)
		var tide := 1.-pow(1.-u,3.)
		sea.pose(13.39+j*.73/30.,Vector2.ZERO,.03)
		cam.position = Vector3(1.63-1.1*tide+u,4.66+.79*tide,-73.61-2.97*tide-2.54*u)
		cam.rotation_degrees = Vector3(-44.+30.8*swing+.39*u,-3.+2.22*tide,0)
		cam.fov = 43.-3.7*tide-.82*u
		await capture()
