extends Node
## Short, inharmonic impact responses of the hollow pipe, solid rail and steps.

const RATE := 22050
var _voices: Array[AudioStreamPlayer] = []


func prepare() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for kind in 4:
		var player := AudioStreamPlayer.new()
		player.max_polyphony = 6
		player.stream = _impact(kind)
		add_child(player)
		_voices.append(player)


func _impact(kind: int) -> AudioStreamWAV:
	var random := RandomNumberGenerator.new()
	random.seed = 448 + kind
	var pcm := PackedByteArray()
	var samples := int(RATE * [.69, .91, .58, .28][kind])
	var hz := Vector3(272,831,1723)
	match kind:
		1: hz = Vector3(421,1367,2871)
		2: hz = Vector3(319,927,1408)
		3: hz = Vector3(84,156,338)
	pcm.resize(samples * 2)
	var rumble := 0.
	for i in samples:
		var t := float(i) / RATE
		var noise := random.randf_range(-1.,1.)
		rumble = .63*rumble + .37*noise
		var phi := hz * (TAU*t)
		var k: float = t * [1.,.67,1.38,4.84][kind]
		var v := .39*sin(phi.x)*exp(-k*9.4)+.22*sin(phi.y)*exp(-k*14.)+.13*sin(phi.z)*exp(-k*31.)
		if kind == 3:
			v = v*.55 + rumble*(.45*exp(-t*24.)+.15*exp(-absf(t-.071)*41.))
		else:
			v += rumble*.64*exp(-t*160.) + .069*sin(phi.y*1.015)*exp(-k*8.)
		pcm.encode_s16(i*2,clampi(int(v*30100.*smoothstep(0.,.0018,t)),-32760,32760))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = pcm
	return wav


func hit(which: int, echo: bool, power: float) -> void:
	if _voices.is_empty():
		return
	var voice := _voices[which]
	voice.volume_db = (-12. if echo else -8.) + linear_to_db(power)
	voice.pitch_scale = .925 if echo else 1.
	voice.play()


func step(index: int) -> void:
	if _voices.is_empty():
		return
	_voices[3].volume_db = -14.
	_voices[3].pitch_scale = 1.09 if index else .94
	_voices[3].play()


func ring(power: float) -> void:
	if _voices.is_empty():
		return
	_voices[0].pitch_scale = .74
	_voices[0].volume_db = -9. + linear_to_db(power)
	_voices[0].play()
