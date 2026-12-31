extends Node
# dev-only: can a player really aim at each interaction? Tries standing spots around it and uses the real look ray.
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func P() -> Player: return G.player
func ints() -> Array: return G.level.find_children("*", "Interact", true, false)
func free_at(p: Vector3) -> bool:
	var s := CapsuleShape3D.new(); s.radius = .29; s.height = 1.6; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 1 | 32; q.transform.origin = p + Vector3.UP * 1.0; return P().get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func key(on: bool) -> void: var e := InputEventAction.new(); e.action = "use"; e.pressed = on; Input.parse_input_event(e)
func check(tag_: String) -> void:
	P().set_physics_process(false); P().no_weapons = true
	for i in ints():
		if i.has_meta("seen") or not i.enabled: continue
		i.set_meta("seen", 1); var best := {}; var good := 0; var spots := 0; var hit := {}; var fl: float = 0.0
		for r in [.8, 1.1, 1.5, 1.9]:
			for a in 16:
				var c: Vector3 = i.global_position + Vector3(cos(a * TAU / 16) * r, 0, sin(a * TAU / 16) * r); var q := PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * 3.0, 1); var h: Dictionary = P().get_world_3d().direct_space_state.intersect_ray(q)
				if h.is_empty(): continue
				var p: Vector3 = h.position + Vector3.UP * .03; if not free_at(p): continue
				spots += 1; P().global_position = p; P().height = 1.72; P().head.position = Vector3(0, 1.72, 0); P().rotation = Vector3.ZERO; P().head.rotation = Vector3.ZERO; P().cam.rotation = Vector3.ZERO; P().head.look_at(i.global_position); P().ray.force_raycast_update()
				if P().ray.get_collider() == i: good += 1; best = {"p": p, "r": P().head.rotation}
				if P().ray.get_collider() == i: pass
				elif P().ray.get_collider(): var n: String = P().ray.get_collider().get_parent().name if not P().ray.get_collider() is Interact else "INT:" + P().ray.get_collider().prompt; hit[n] = hit.get(n, 0) + 1
		var held_ok := "-"
		if not best.is_empty(): # really hold F, with the real effect swapped out
			var act_: Callable = i.action; var one: bool = i.one_shot; var g_: Callable = i.gate; var f := [0]; i.action = func(): f[0] += 1
			i.one_shot = false; i.gate = Callable(); P().global_position = best.p; P().head.rotation = best.r; P().hold_wait = false; P().hold_t = 0.0; var head_p: Vector3 = P().head.position; P().set_process(false); P().head.position = Vector3(0, 1.72, 0)
			await get_tree().physics_frame; await get_tree().physics_frame; key(true); var bar := 0.0; var t := 0.0; var txt := ""
			while t < i.hold + .5: await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; P()._interact(dt); bar = maxf(bar, P().hud.hold); if P().hud.hold > .3: txt = P().hud.l_prompt.text
			key(false); await get_tree().process_frame; P()._interact(.01); P().head.position = head_p; P().set_process(true); i.action = act_; i.one_shot = one; i.gate = g_; held_ok = "F x%d in %.1fs bar %d%% '%s'" % [f[0], i.hold, int(bar * 100), txt]
			if f[0] != 1: good = 0
		print("%s %-8s %-34s aimable %d/%d  %s %s" % ["OK  " if good >= 3 else "BAD ", tag_, i.prompt.left(34), good, spots, held_ok, hit if good < 6 else ""])
	P().set_physics_process(true)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); G.progress.accepted = true; G.main.go("hub"); await w(1.2); await check("hub")
	G.main.go("tutorial"); await w(1.2); var L = G.level; L._dark(); await w(.2); P().global_position = L.m("dark") + Vector3(0, .1, .6); await w(2.5); P().torch_on = true; await w(.2); P().nvg_on = true; await w(.3); L.used["battery"] = 1; await w(.4); await check("dark")
	G.main.go("tutorial", 1); await w(1.2); L = G.level; await check("range"); L._breach([]); await w(.4); await check("breach"); L.snaking = false
	L.used["x"] = 1; for i in L.find_children("*", "Interact", true, false): if i.prompt.contains("snake"): L.auto_skip = true; i.fire(); await w(1.5)
	await check("door"); L._rappel(); await w(.3); await check("rappel"); L._air(); await w(.3); await check("air")
	G.main.go("mission1", 3); await w(1.5); await check("mission"); G.level._gen_wait(); await w(.3); await check("gen"); G.level._drop_spot(); await w(.3); await check("hold"); G.main.go("mission1", 0); await w(1.5); await check("start"); get_tree().quit()
