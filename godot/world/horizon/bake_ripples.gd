extends SceneTree
## Offline rebuild from the godot/ directory.
## godot --headless --script res://world/horizon/bake_ripples.gd
## Tile of wind ripples, 16 metres square. RG encodes the gradient,
## B the surface displacement and A the local compression along each wave.

const SIZE := 384
const COUNT := 96


func _initialize() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 62
	var modes := PackedVector2Array()
	var phase := PackedFloat32Array()
	var weights := PackedVector4Array()
	for i in COUNT:
		var frequency := roundf(exp(random.randf_range(log(4.0), log(69.0))))
		var angle := random.randfn(0.0, 0.46)
		var cycles := Vector2(roundf(sin(angle) * frequency), roundf(cos(angle) * frequency))
		var steep := 0.0148 * pow(12.0 / frequency, 0.17)
		var dir := cycles.normalized()
		modes.append(cycles * TAU / SIZE)
		phase.append(random.randf_range(0.0, TAU))
		weights.append(Vector4(dir.x * steep, dir.y * steep, steep * 16.0 / (cycles.length() * TAU), steep))
	# Sum the sinusoidal modes using an incremental rotation along each scanline.
	var pixels := PackedVector4Array()
	pixels.resize(SIZE * SIZE)
	for i in COUNT:
		var k := modes[i]
		var w := weights[i]
		var dx := Vector2(cos(k.x), sin(k.x))
		for y in SIZE:
			var theta := phase[i] + y * k.y
			var a := Vector2(cos(theta), sin(theta))
			for x in SIZE:
				pixels[y * SIZE + x] += Vector4(a.x, a.x, a.y, a.y) * w
				a = Vector2(a.x * dx.x - a.y * dx.y, a.y * dx.x + a.x * dx.y)
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var v := pixels[y * SIZE + x] * Vector4(3.4, 1.8, 5.9, 1.67)
			image.set_pixel(x, y, Color(0.5 + v.x, 0.5 + v.y, 0.5 + v.z, 0.5 + v.w))
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	var status := ResourceSaver.save(texture, "res://world/horizon/ripples.res", ResourceSaver.FLAG_COMPRESS)
	quit(status)
