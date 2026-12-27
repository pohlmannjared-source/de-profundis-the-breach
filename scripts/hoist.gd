class_name Hoist
extends Node3D
## The armoured cage: gates, lever and vertical travel. Carries the player with it.
var n: Node3D
var gl: MeshInstance3D
var gr: MeshInstance3D
var wall: StaticBody3D
var lever: Interact
var speed := 0.0
var want := 0.0
var goal := 0.0
var snd: AudioStreamPlayer3D
var ride := true
var cables: Node3D
var top := INF             ## where the ropes go into the roof above: they stop there, however low the cage is
var lamp := OmniLight3D.new()
signal arrived
static func wrap(node: Node3D) -> Hoist:
	var h := Hoist.new(); h.n = node; h.gl = node.find_children("GateL", "MeshInstance3D", true, false)[0]; h.gr = node.find_children("GateR", "MeshInstance3D", true, false)[0]; node.add_child(h); return h
func _ready() -> void:
	cables = n.find_children("Cables", "MeshInstance3D", true, false)[0]
	if G.level is Mission:
		var bx: Node3D = LevelLoader.fetch("resupply").instantiate(); bx.name = "Resupply"; n.add_child(bx); bx.position = Vector3(-1.43, .482, -.25); bx.rotation.y = PI / 2; var ok := OmniLight3D.new(); ok.light_color = Color(.45, 1, .55); ok.light_energy = .35; ok.omni_range = 1.3; ok.position = Vector3(0, .55, .25); bx.add_child(ok)
	wall = StaticBody3D.new(); wall.set_meta("surf", "metal"); wall.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(3.3, 2.6, .1); c.shape = b; wall.add_child(c); n.add_child(wall); wall.position = Vector3(0, 1.3, 1.42); goal = n.position.y
	var fl := StaticBody3D.new(); fl.set_meta("surf", "metal"); var fc := CollisionShape3D.new(); var fb := BoxShape3D.new(); fb.size = Vector3(3.5, .5, 2.9); fc.shape = fb; fl.add_child(fc); n.add_child(fl); fl.position.y = -.25
	for w in [[Vector3(3.6, 2.8, .12), Vector3(0, 1.3, -1.46)], [Vector3(.12, 2.8, 3.0), Vector3(-1.76, 1.3, 0)], [Vector3(.12, 2.8, 3.0), Vector3(1.76, 1.3, 0)]]: # sides and back
		var sw := StaticBody3D.new(); sw.set_meta("surf", "metal"); sw.set_meta("no_mantle", true); var sc := CollisionShape3D.new(); var sb := BoxShape3D.new(); sb.size = w[0]; sc.shape = sb; sw.add_child(sc); n.add_child(sw); sw.position = w[1]
	lever = Interact.make(n, n.to_global(Vector3(1.50, 1.30, .80)), Vector3(.5, .7, .6), "Hoist lever", Callable()); lamp.position = Vector3(0, 2.35, 0); lamp.light_color = Color(1, .72, .42); lamp.light_energy = 2.6; lamp.omni_range = 5.5; lamp.shadow_enabled = true; lamp.light_size = .05; n.add_child(lamp); snd = Snd.loop3d("hoist", n, -60, 45, 6); gate(true, true)
	var floods := SpotLight3D.new(); floods.position = Vector3(0, 3.1, 1.65); floods.rotation = Vector3(-.28, PI, 0); floods.spot_range = 16; floods.spot_angle = 48; floods.light_energy = 3.5; floods.light_color = Color(.86, .93, 1); floods.light_volumetric_fog_energy = 1.4; n.add_child(floods)
func gate(op: bool, now := false) -> void:
	var a := .42 if op else 2.12; var b_ := .5 if op else 2.62
	if now: gl.scale.x = a; gr.scale.x = b_
	else: var t := create_tween(); t.set_parallel(); t.tween_property(gl, "scale:x", a, 1.2).set_trans(Tween.TRANS_SINE); t.tween_property(gr, "scale:x", b_, 1.2).set_trans(Tween.TRANS_SINE); Snd.here("gate", n.global_position + Vector3(0, 1, 1.4), -2); G.make_noise(n.global_position, 12.0, self)
	wall.process_mode = Node.PROCESS_MODE_INHERIT; (wall.get_child(0) as CollisionShape3D).set_deferred("disabled", op)
func travel(y: float, v := 3.0) -> void: goal = y; want = v; Snd.here("lever", n.global_position + Vector3.UP, 0)
func set_ride(on: bool) -> void: ride = on
func inside(p: Vector3) -> bool: var l := n.to_local(p); return absf(l.x) < 1.6 and absf(l.z) < 1.35 and l.y > -.6 and l.y < 2.6
func _physics_process(dt: float) -> void:
	if top < INF: var ln := (top - n.global_position.y - 3.7) / 40.0; cables.visible = ln > .001; cables.scale.y = clampf(ln, .001, 1.0)
	var d := goal - n.position.y; if absf(d) < .002 and speed == 0.0: return
	var v := minf(want, sqrt(2.0 * .9 * absf(d)) + .05); speed = move_toward(speed, v, dt * 1.2); var mv := signf(d) * minf(speed * dt, absf(d)); var p: Player = G.player; var carry: bool = ride and is_instance_valid(p) and inside(p.global_position)
	n.position.y += mv
	if carry: p.global_position.y = maxf(p.global_position.y + mv, n.global_position.y); p.shake = maxf(p.shake, .05 + .03 * sin(Time.get_ticks_msec() * .004))
	snd.volume_db = lerpf(snd.volume_db, linear_to_db(clampf(speed / 3.0, .001, 1.0)) - 3.0, dt * 4); snd.pitch_scale = .7 + speed * .12
	if absf(goal - n.position.y) < .003: n.position.y = goal; speed = 0.0; snd.volume_db = -60; Snd.here("shield_hit", n.global_position, -6, .7); if carry: p.shake = .7
	if speed == 0.0: arrived.emit()
