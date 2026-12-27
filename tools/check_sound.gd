extends SceneTree
const Stage := preload("res://sound/shore.gd")
var stage: Stage
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func verify(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _check_stage_time() -> void:
	stage.cue(&"shell")
	stage.cue(&"hall_show")
	verify(not stage._effects.any(func(fx): return fx.stream==Stage.SHELL and fx.playing),"Spiral tail overlapped the song")
	stage._output_delay = .04
	var start := stage._cursor_usec
	verify(is_equal_approx(stage._audible_time(.0,start+240000),.20),"A missed frame slowed a cursorless performance")
	verify(is_equal_approx(stage._audible_time(.32,start+320000),.28),"Speaker latency missing")
	verify(is_equal_approx(stage._audible_time(.32,start+367000),.327),"Stage stalled between sample reports")
	verify(is_equal_approx(stage._audible_time(.35,start+368000),.327),"Late report repeated a beat")
	verify(is_equal_approx(stage._audible_time(19.24,start+19240000),19.2),"Stage lost the refrain after a skipped frame")
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	verify(stage._pause_usec>0,"Conductor ignored the album pause")
	stage.process_mode = Node.PROCESS_MODE_INHERIT
	verify(stage._pause_usec==0,"Conductor stayed paused")
	stage.cue(&"show_stop")
	stage.cue(&"hall_show")
	verify(stage._beat_time==0. and stage._audio_cursor==0.,"Replay inherited the previous song position")


func run() -> void:
	stage = Stage.new()
	root.add_child(stage)
	stage.enter(0)
	verify(Stage.COVER.loop and stage.piano.playing and stage.piano.stream==Stage.COVER,"Cover music did not loop")
	stage._process(1.4)
	var close_db := stage.piano.volume_db
	stage.sea_view(1.)
	stage._process(1.4)
	verify(stage.piano.volume_db<close_db-3.5 and stage._sea.volume_db> -1.,"Bay did not ease the cover music back")
	stage.set_muted(true)
	verify(AudioServer.is_bus_mute(0),"Cover mute")
	stage.set_muted(false)
	stage.leave()
	await process_frame
	stage.queue_free()
	await process_frame
	stage = Stage.new()
	root.add_child(stage)
	verify(Stage.SEA.loop and Stage.FAN.loop and Stage.PAPER.loop_mode==AudioStreamWAV.LOOP_FORWARD,"loops")
	stage.enter(1)
	verify(stage._lane.playing and Stage.LANE.loop,"Street ambience")
	stage.cue(&"phone")
	stage.cue(&"where_phone")
	await process_frame
	verify(stage.line.playing and stage.line.stream==Stage.LINES[&"where_phone"],"Telephone voice")
	stage.cue(&"carry_sea")
	verify(stage.line.playing and stage.motif.playing,"Two roles and melody")
	stage.cue(&"skip_call")
	verify(not stage.line.playing and not stage.motif.playing,"Skip call")
	stage.point(Vector2(1300,400))
	stage.cue(&"sparrows")
	verify(stage._effects.any(func(fx): return fx.playing and fx.position.x>800.),"Foley perspective")
	stage.enter(5)
	stage.cue(&"pencil",.78)
	await process_frame
	verify(stage._pencil.playing and Stage.PENCIL.loop,"Pencil reaches the paper")
	stage.cue(&"pencil",0.)
	await create_timer(.34).timeout
	verify(not stage._pencil.playing,"Pencil stopped")
	stage.cue(&"paper",.202)
	await create_timer(.08).timeout
	verify(not stage._paper.playing,"no drag on entry")
	for t in 12:
		stage.cue(&"paper",.2+t*.026)
		await process_frame
	verify(stage._paper.playing,"drag active")
	await create_timer(.31).timeout
	verify(not stage._paper.playing,"drag paused")
	stage.cue(&"paper",.178)
	await process_frame
	await process_frame
	verify(stage._paper.playing,"reverse")
	stage.cue(&"aligned")
	await create_timer(.29).timeout
	verify(not stage._paper.playing and stage.piano.playing,"aligned")
	var end := stage._score_end
	stage.cue(&"shift_preview")
	stage.cue(&"paper",.76)
	stage.cue(&"shift_cancel")
	verify(stage._aligned and stage._score_end==end,"Wall preview altered music on cancel")
	stage.leave()
	await create_timer(.32).timeout
	verify(stage.piano.volume_db<=-68.,"fade")
	stage.queue_free()
	await process_frame
	stage=Stage.new()
	root.add_child(stage)
	stage.begin()
	stage.music()
	for i in 200:
		stage.flap(.72)
		stage.ripple(1.17)
		stage.take()
	verify(stage._effects.filter(func(p):return p.playing).size()==3,"retrigger cap")
	verify(stage.get_child_count()==16,"pool reuse")
	stage.set_muted(true)
	verify(AudioServer.is_bus_mute(0),"master muted")
	stage.begin()
	verify(stage.muted and not stage.piano.playing,"replay")
	stage.set_muted(false)
	verify(not AudioServer.is_bus_mute(0),"master unmuted")
	stage.sea_view(1.)
	await create_timer(.6).timeout
	verify(stage._sea.volume_db > 1.4 and stage.surf.volume_db<-15.,"bay")
	stage.queue_free()
	await process_frame
	stage=Stage.new()
	root.add_child(stage)
	stage.enter(3)
	stage.cue(&"horn")
	await create_timer(1.52).timeout
	verify(stage.motif.playing and stage.motif.stream==Stage.CHANNEL,"The horn cut off the crossing phrase")
	stage.cue(&"sunrise")
	await create_timer(.92).timeout
	verify(stage.piano.playing and stage.piano.stream==Stage.SETTING and not stage.motif.playing,"Sunset music handoff")
	stage.cue(&"sticks")
	await create_timer(2.35).timeout
	verify(not stage.piano.playing,"Kitchen score continued after the reveal")
	stage.queue_free()
	await process_frame
	stage=Stage.new()
	root.add_child(stage)
	stage.enter(6)
	stage.cue(&"welcome")
	stage.cue(&"listen")
	await create_timer(.24).timeout
	verify(stage.line.volume_db<-60.,"Welcome gives way to knocks")
	verify(not stage.piano.playing and not stage.breath.playing,"no melody over knocks")
	stage.sing(.96)
	stage.cue(&"memory")
	await create_timer(.15).timeout
	verify(stage.piano.playing and not stage.breath.playing,"piano before whale")
	await create_timer(.56).timeout
	var prior:=stage.piano.get_playback_position()
	verify(stage.breath.playing,"whale")
	stage.cue(&"memory")
	await create_timer(.2).timeout
	verify(stage.piano.get_playback_position()>prior,"memory continues without rewind")
	stage.cue(&"fold")
	await create_timer(2.46).timeout
	verify(not stage.piano.playing,"fold closes score")
	stage.queue_free()
	await process_frame
	stage = Stage.new()
	root.add_child(stage)
	stage.enter(4)
	_check_stage_time()
	for song in Stage.PERFORMANCES:
		var track: AudioStream = Stage.PERFORMANCES[song][0]
		stage.cue(song)
		verify(stage.piano.stream==track and stage._performing,"No performance for "+song)
		verify(not track.loop,"Performance looped at its end")
		stage.set_muted(true)
		stage.cue(&"show_stop")
		stage._process(.26)
		verify(not stage.piano.playing and not stage._performing,"Interrupted score survived")
		stage.set_muted(false)
	stage.cue(&"spout")
	verify(stage._effects.any(func(fx): return fx.stream==Stage.SPOUT and fx.playing),"No fountain breath")
	stage.cue(&"fly_home")
	verify(stage.piano.stream==Stage.ASCENT and stage.piano.playing,"Missing flight score")
	stage.cue(&"sheet_pass")
	verify(stage.motif.stream==Stage.BILLOW and stage.motif.playing,"Missing cotton pass")
	stage.leave(.14)
	stage.cue(&"hall_show")
	verify(stage.piano.stream==Stage.ASCENT,"Music restarted while leaving")
	stage.queue_free()
	await create_timer(.26).timeout
	print("Audio checks ",failures," failures")
	quit(int(failures>0))
