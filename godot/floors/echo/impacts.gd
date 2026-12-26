extends SceneTree
## Offline synthesis. Run with --headless --path godot --script res://floors/echo/impacts.gd.
## Each resonance is (frequency, amplitude, decay per second). No runtime PCM synthesis.

const RATE := 24000
const FOLDER := "res://floors/echo/"
const MODES := {
	"rail": [Vector3(267,.46,12), Vector3(804,.3,13), Vector3(1685,.19,22), Vector3(2804,.11,34)],
	"pipe": [Vector3(402,.28,6), Vector3(407,.17,7), Vector3(1247,.41,8), Vector3(2119,.21,15), Vector3(3508,.13,21)],
	"iron": [Vector3(306,.4,14), Vector3(895,.27,17), Vector3(1466,.23,24), Vector3(2590,.15,31), Vector3(2914,.08,22)],
	"foot": [Vector3(88,.29,28), Vector3(168,.18,19), Vector3(317,.09,33)],
	"pane": [Vector3(669,.28,19), Vector3(1609,.35,11), Vector3(2712,.24,8), Vector3(2722,.17,9), Vector3(4258,.094,21)],
	"door": [Vector3(111,.41,28), Vector3(178,.29,33), Vector3(292,.23,30), Vector3(687,.2,55), Vector3(1089,.14,87)],
	"chime": [Vector3(890,.26,9), Vector3(1234,.26,8), Vector3(1755,.21,11), Vector3(2972,.11,12)],
	"knuckle": [Vector3(227,.36,50), Vector3(328,.32,42), Vector3(749,.26,62), Vector3(1334,.25,78), Vector3(2118,.11,130)],
}

func _voice(key: String, pan: float, duration: float, noise: float, returning := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 765 + key.length()
	var count := roundi(RATE*duration)
	var direct := PackedFloat32Array()
	direct.resize(count)
	var low := 0.
	var softened := 0.
	for i in count:
		var t := float(i)/RATE
		var v := 0.
		var k := 0
		for mode: Vector3 in MODES[key]:
			var age := t
			if key == "chime":
				age -= [0.,.048,.143,.247][k]
			k += 1
			if age >= 0.:
				v += mode.y * sin(TAU*age*mode.x)*exp(-age*mode.z)*smoothstep(0.,.0011,age)
		var raw := rng.randf_range(-1.,1.)
		low = lerpf(low,raw,.43)
		v += noise*(.83*low+.17*raw)*exp(-t*149.)
		if key == "foot":
			v += low*(.49*exp(-t*27.)+.35*exp(-absf(t-.083)*37.))
		if key == "door":
			v += low*.27*exp(-absf(t-.035)*153.)
		softened = lerpf(softened,v,.33 if returning else .91)
		direct[i] = softened*smoothstep(0.,.00055,t)
	# The near wall and the ceiling feed a short diffuse tail on the opposite side.
	var pcm := PackedByteArray()
	pcm.resize(count*4)
	var mixed := PackedVector2Array()
	mixed.resize(count)
	var room := .19 if key == "knuckle" else (1.24 if returning else .8)
	var delays := [327,553,821,1148,1593,1831,2205,3197,4319]
	var peak := .001
	var stereo := Vector2(sqrt(1.-pan),sqrt(1.+pan))
	var damp := Vector2.ZERO
	for i in count:
		var bounce := Vector2.ZERO
		for j in delays.size():
			var at := i-int(delays[j])
			if at < 0:
				break
			bounce += Vector2(direct[at],direct[maxi(0,at-41+j*3)]) * (.205/(1.+.47*j))
		damp = damp.lerp(bounce,.34)
		var frame := direct[i]*stereo + room*damp*Vector2(stereo.y,stereo.x)
		frame *= 1.-smoothstep(.87*duration,duration,float(i)/RATE)
		peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		mixed[i] = frame
	for i in count:
		var v := mixed[i]*(29200./peak)
		pcm.encode_s16(4*i,roundi(v.x))
		pcm.encode_s16(4*i+2,roundi(v.y))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = true
	wav.data = pcm
	var name := key + ("_answer" if returning else "")
	var err := ResourceSaver.save(wav,FOLDER+name+".res",ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("Cannot save "+name)

func _initialize() -> void:
	_voice("rail",-.21,.71,.5)
	_voice("pipe",-.55,1.18,.44)
	_voice("iron",.4,.59,.49)
	_voice("foot",-.13,.38,.17)
	_voice("pane",-.47,.91,.43)
	_voice("door",.69,.4,.71)
	_voice("chime",-.28,1.24,.27)
	_voice("knuckle",.14,.225,.73)
	_voice("pipe",-.39,1.23,.27,true)
	_voice("iron",.26,.7,.3,true)
	quit()
