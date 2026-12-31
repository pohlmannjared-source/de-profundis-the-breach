extends "res://tools/econtest.gd"
# dev-only: resupply in the cage, aiming with one arm full, difficulty, the sealed boiler house
func _cage() -> void:
	var L = G.level; P().god = true; await w(.4); for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	L.hoist.n.position.y = 0.0; L.hoist.goal = 0.0; L._landed(); await w(1.4)
	var i: Interact = L.find_children("*", "Interact", true, false).filter(func(q): return q.prompt == "Take your resupply")[0]; var a: String = L._ammo(); var was := [int(P().inv.get(a, 0)), int(P().inv.get("mags_p", 0)), int(P().inv.get("battery", 0))]
	await tp(L.hoist.n.global_position + Vector3(-.4, .05, -.2)); aim(i.global_position); await w(.3); print("#  ", P().hud.l_prompt.text); ev("use", true); await w(1.2); ev("use", false); await w(.3)
	ok(int(P().inv[a]) == was[0] + (5 if a == "shells" else 3) and int(P().inv.mags_p) == was[1] + (3 if a == "mags_p" else 0) + 2 and int(P().inv.battery) == was[2] + 1, "resupply: %s %s -> %d %d %d" % [a, was, P().inv[a], P().inv.mags_p, P().inv.battery]); ok(not i.enabled, "only once")
func mission1() -> void:
	await _cage(); var L = G.level; L.ev("_rec", [Net.me(), Transform3D.IDENTITY]); await tp(L.m("j1") + Vector3.UP * .1); await w(1.0); ev("aim", true); await w(1.2); var m = P().wm(); ok(P().wid() == "pistol" and P().ads > .98 and absf(m.position.x) < .012 and absf(m.position.y + m.sight) < .012, "pistol aimed with the recorder: %s sight %.3f ads %.2f" % [m.position.snapped(Vector3.ONE * .001), m.sight, P().ads]); ev("aim", false)
	for d in 4: G.progress.diff = d; var c := Creature.spawn(L.m("j1"), Creature.DORMANT, 0); print("#  ", G.dif().name, " hp ", c.hp, " run ", c.speed_run, " hear ", c.hearing, " pack of 3 -> ", L._pack("cr_h1", 3).size())
	G.progress.diff = 0
func mission2() -> void:
	var L = G.level; ok(not L.north.open and not L.south.open and L.door_gate() != "", "boiler house shut"); L._sluice(2, true); await w(3.2); ok(L.south.open and not L.north.open and L.door_gate() == "", "gate 3 frees the drain door and the walkway door"); L._way_home(); await w(3.0); ok(L.north.open, "gallery door opens for the way home"); await _cage()
func mission3() -> void: await _cage()
func mission4() -> void: await L4()
func L4() -> void: var L = G.level; L.hoist = L.second; await _cage()
func hub() -> void:
	for i in 4: G.progress.accepted = true; G.progress.sel = i; G.main.show_brief(Callable()); await w(.4); print("#  panel ", G.main.menus.root.find_children("*", "PanelContainer", true, false)[-1].get_global_rect())
	await w(.5); await click("HARD"); await w(.2); ok(G.progress.diff == 2 and G.dif().name == "EASY", "hard chosen, the hub itself unaffected"); G.progress.diff = 0; G.save()
