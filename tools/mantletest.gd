extends Node
# dev-only: climbs with the real jump key in every awkward situation and checks nothing is left broken
var bad := 0
var P: Player
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func ev(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func press(a: String, t := .08) -> void: ev(a, true); await w(t); ev(a, false); await w(.03)
func ok(c: bool, m: String) -> void:
	print("ok   " if c else "BAD  ", m); if not c: bad += 1
func put(p: Vector3, to: Vector3) -> void: P.global_position = p; P.velocity = Vector3.ZERO; P.face(to); P.crouch_toggle = false; await w(.45)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); P = G.player; P.god = true; var L = G.level; P.frozen = false; P.disarm(false); var A := Vector3(1.6, .02, 47.95); var far := Vector3(1.6, 0, 60)
	await put(A, far); ok(P.hud.l_prompt.text.contains("Climb"), "hint shown: " + P.hud.l_prompt.text); await press("jump"); await w(.35); ok(P.mant.size() > 0 and P.mant_w > .5, "climbing, gun lowered"); var ymax := 0.0
	while P.mant.size() > 0: ymax = maxf(ymax, P.global_position.y); await get_tree().physics_frame
	await w(.7); ok(P.global_position.z > 49 and P.global_position.y < .1 and P.is_on_floor(), "over the counter: %s peak %.2f" % [P.global_position, ymax]); ok(absf(P.height - 1.72) < .05 and not P.crouching, "standing again")
	await put(Vector3(1.6, .02, 49.4), A); await press("jump"); await w(1.6); ok(P.global_position.z < 48.3, "and back: %s" % P.global_position)
	await put(A, far); ev("fwd", true); await press("jump"); await w(1.5); ev("fwd", false); ok(P.global_position.z > 49, "while walking into it"); 
	await put(A, far + Vector3(9, 0, 0)); await press("jump"); await w(1.6); ok(P.global_position.z > 48.9 or P.global_position.z < 48.3, "at an angle: %s" % P.global_position); ok(P._fits(P.global_position + Vector3.UP * .02, 1.6), "not inside anything")
	await put(A, A + Vector3(0, 0, -5)); await press("jump"); await w(.2); ok(P.mant.is_empty(), "facing away just jumps"); await w(.8)
	await put(A, far); await press("crouch_t"); await w(.5); await press("jump"); await w(1.6); ok(P.global_position.z > 49, "from a crouch"); await press("crouch_t"); P.crouch_toggle = false; await w(.5)
	await put(A, far); P.ammo[P.wid()] = 3; await press("reload"); await w(.3); await press("jump"); ev("fire", true); await w(.4); var am: int = P.ammo[P.wid()]; ev("fire", false); ok(am == 3, "cannot shoot mid-climb"); await w(4.0); ok(P.state == "" and P.global_position.z > 49, "reload finished: state='%s' ammo %d" % [P.state, P.ammo[P.wid()]])
	await put(A, far); await press("jump"); await w(.25); P.global_position = Vector3(0, .1, 46); await w(.4); ok(P.mant.is_empty() and P.global_position.distance_to(Vector3(0, 0, 46)) < .3, "moved by a script mid-climb: lets go")
	await put(A, far); await press("jump"); await w(.25); P.frozen = true; await w(1.4); ok(P.mant.is_empty() and P.global_position.y < .1, "cutscene mid-climb: lands"); P.frozen = false
	await put(A, far); await press("jump"); await w(.3); get_tree().paused = true; var y0 := P.global_position; await w(.5); ok(P.global_position == y0, "pause holds still"); get_tree().paused = false; await w(1.4); ok(P.global_position.z > 49, "and carries on")
	await put(A, far); P.carrying = Node3D.new(); add_child(P.carrying); await press("jump"); await w(1.2); ok(P.global_position.z < 48.3, "not with hands full"); P.carrying = null
	var l: Dictionary = G.DEFAULT.duplicate(true); l.primary = "shield"; P.equip(l); await put(A, far); ev("aim", true); await w(.5); await press("jump"); await w(.35); var su := P.shield_up; await w(1.4); ev("aim", false); ok(su < .6 and P.global_position.z > 49, "with the shield: lowers it, %.2f" % su); ok(P.shield_node.visible, "shield still there")
	var c := Creature.spawn(Vector3(1.6, .05, 49.45), Creature.WANDER, 0); c.set_physics_process(false); await put(A, far); await press("jump"); await w(1.4); ok(P.global_position.z < 48.95, "will not climb into a creature"); c.queue_free()
	for i in 40: await put(Vector3(randf_range(-4.3, 6.2), .05, 47.9), far); await press("jump", .04); await w(1.35); if not P._fits(P.global_position + Vector3.UP * .02, .95) or P.global_position.y < -.1: ok(false, "random spot stuck at %s" % P.global_position)
	print("DONE bad=", bad); get_tree().quit()
