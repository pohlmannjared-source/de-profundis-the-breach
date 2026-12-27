extends Node
## One-shot and looping sound with a cave reverb bus.

var _c := {}
var loops := {}
var voices := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in [["Music", "Master"], ["SFX", "Master"], ["UI", "Master"], ["Cave", "SFX"]]:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b[0]); AudioServer.set_bus_send(i, b[1])
	var r := AudioEffectReverb.new(); r.room_size = .72; r.damping = .45; r.wet = .20; r.dry = .92; r.predelay_msec = 40; r.hipass = .25; AudioServer.add_bus_effect(AudioServer.get_bus_index("Cave"), r)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20000; AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), lp)
	# earphone safety: nothing below 42 Hz, a gentle low-end trim, and a hard ceiling so stacked sounds cannot clip
	var hi := AudioEffectHighPassFilter.new(); hi.cutoff_hz = 42.0; hi.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(0, hi)
	var ls := AudioEffectLowShelfFilter.new(); ls.cutoff_hz = 110.0; ls.gain = .8; AudioServer.add_bus_effect(0, ls)
	var li := AudioEffectHardLimiter.new(); li.ceiling_db = -2.0; li.pre_gain_db = 0.0; li.release = .12; AudioServer.add_bus_effect(0, li)

func muffle(a: float) -> void: ## 0 clear .. 1 underwater-thick; used for stress and masks
	var e: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 0); e.cutoff_hz = lerpf(20000, 1100, clampf(a, 0, 1) ** .4) if a > .02 else 20000.0

## Some sounds have several takes: name, name_2, name_3 ... Never the same one twice running.
var _v := {}
var _last := {}
func take(n: String) -> String:
	if not _v.has(n):
		var k := 1
		while ResourceLoader.exists("res://assets/audio/%s_%d.ogg" % [n, k + 1]): k += 1
		_v[n] = k
	if _v[n] < 2: return n
	var i: int = randi() % int(_v[n]); if i == _last.get(n, -1): i = (i + 1) % int(_v[n])
	_last[n] = i; return n if i == 0 else "%s_%d" % [n, i + 1]

func get_s(n: String) -> AudioStream:
	if not _c.has(n): _c[n] = load("res://assets/audio/%s.ogg" % n)
	return _c[n]

func play(n: String, vol := 0.0, pitch := 1.0, bus := "SFX") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = get_s(take(n)); p.volume_db = vol; p.pitch_scale = pitch; p.bus = bus; add_child(p); p.play(); p.finished.connect(p.queue_free); return p

func at(n: String, pos: Vector3, vol := 0.0, pitch := 1.0, dist := 40.0, unit := 4.0) -> AudioStreamPlayer3D: ## heard by the whole squad when the host makes it
	if Net.on and Net.host and not Net.echo: Net.snd(n, pos, vol, pitch, dist, unit)
	return here(n, pos, vol, pitch, dist, unit)

func here(n: String, pos: Vector3, vol := 0.0, pitch := 1.0, dist := 40.0, unit := 4.0) -> AudioStreamPlayer3D: ## this machine only. Returns null when nobody could hear it
	var ears := get_viewport().get_camera_3d()
	if ears and ears.is_inside_tree() and ears.global_position.distance_to(pos) > dist + 1.0: return null # too far to hear: do not even start it
	if voices >= 36: return null # keeps the mixer calm in a big fight
	var host: Node = G.level if is_instance_valid(G.level) else self
	var p := AudioStreamPlayer3D.new(); p.stream = get_s(take(n)); p.volume_db = vol; p.pitch_scale = pitch; p.bus = "Cave"; p.max_distance = dist; p.unit_size = unit; p.attenuation_filter_cutoff_hz = 7000; host.add_child(p); p.global_position = pos; p.play(); p.finished.connect(p.queue_free); voices += 1; p.tree_exited.connect(func(): voices -= 1); return p

func loop3d(n: String, parent: Node3D, vol := 0.0, dist := 25.0, unit := 3.0) -> AudioStreamPlayer3D:
	var s: AudioStreamOggVorbis = get_s(n).duplicate(); s.loop = true; var p := AudioStreamPlayer3D.new(); p.stream = s; p.volume_db = vol; p.bus = "Cave"; p.max_distance = dist; p.unit_size = unit; parent.add_child(p); p.play(); return p

func bed(id: String, n: String, vol := 0.0, bus := "SFX", fade := 1.5) -> void: ## named 2D loop with crossfade; empty n stops it
	if loops.has(id):
		var o: AudioStreamPlayer = loops[id][0]
		if loops[id][1] == n: create_tween().tween_property(o, "volume_db", vol, fade); return
		var t := create_tween(); t.tween_property(o, "volume_db", -60.0, fade); t.tween_callback(o.queue_free); loops.erase(id)
	if n == "": return
	var s: AudioStreamOggVorbis = get_s(n).duplicate(); s.loop = true; var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -50; p.bus = bus; add_child(p); p.play(); create_tween().tween_property(p, "volume_db", vol, fade); loops[id] = [p, n]

func stop_all(fade := .8) -> void:
	for k in loops.keys(): bed(k, "", 0, "SFX", fade)
