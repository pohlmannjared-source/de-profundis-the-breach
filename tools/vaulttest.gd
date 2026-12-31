extends "res://tools/econtest.gd"
# dev-only: the vault from start to finish, with real input
func hold_(t: float) -> void: ev("use", true); await w(t); ev("use", false); await w(.15)
func face_drill() -> void: await tp(G.level.m("vltout") + Vector3.UP * .05); aim(G.level.vault.use.global_position); await w(.25)
func go() -> void:
	var L = G.level; var v: Vault = L.vault; ok(v != null, "vault here"); P().god = true; if L.hoist: P().riding = false
	for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	await w(.3); await face_drill(); print("#  ", P().hud.l_prompt.text); var far: Vector3 = L.m(Vault.FROM[L.id][0]); var map := P().get_world_3d().navigation_map
	for k in Vault.FROM[L.id]: var path := NavigationServer3D.map_get_path(map, L.m(k), L.m("vltout"), true); var ln := 0.0; for i in path.size() - 1: ln += path[i].distance_to(path[i + 1]); print("#  way from %s: %.0f m, ends %.1f m off" % [k, ln, path[-1].distance_to(L.m("vltout")) if path.size() else 99.0])
	var pin := NavigationServer3D.map_get_path(map, L.m("vltout"), L.m("vltin"), true); ok(pin.size() > 1 and pin[-1].distance_to(L.m("vltin")) < .8, "they can follow you in")
	ok(not P()._hit(L.m("vltout") + Vector3.UP, L.m("vltin") + Vector3.UP).is_empty(), "shut"); await hold_(1.0); ok(v.on, "running"); await w(6.0); var p0 := v.p; await hold_(.5); ok(not v.on and v.p > .06, "stopped at %.0f%%" % (v.p * 100)); await w(2); ok(v.p < p0 + .02, "stays put"); print("#  ", P().hud.l_prompt.text); await hold_(1.0)
	var secs := 0.0; var jam := 0; var most := 0
	while not v.open and secs < 140.0:
		await w(.5); secs += .5; most = maxi(most, get_tree().get_nodes_in_group("creature").size())
		if v.jammed: jam += 1; var q := v.p; await w(1.0); ok(v.p == q, "jam %d at %.0f%%: %s" % [jam, q * 100, P().hud.l_prompt.text]); aim(v.use.global_position); await w(.1); await hold_(2.9); secs += 4; ok(v.on, "cleared")
	ok(v.open and jam == 2, "open after about %d s; %d waves, most creatures at once %d" % [secs, v.waves, most])
	for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	await w(4.6); var ks: Array = L.finds.keys().filter(func(k): return k.begins_with("vlt_")); ok(ks.size() == 8, "inside: " + ", ".join(ks.map(func(k): return "%s %s" % [L.finds[k][2], Salvage.money(L.finds[k][3])])))
	for k in ks: var at: Vector3 = L.finds[k][1].global_position; var h := P()._hit(at + Vector3.UP * .5, at + Vector3.DOWN * .2); print("#  %s sits %.3f above the table" % [k, at.y - h.position.y if h else 99.0])
	await tp(L.m("vltout") + Vector3.UP * .05); aim(L.m("vltin") + Vector3.UP * 1.5); await w(.2); ev("fwd", true); await w(1.7); ev("fwd", false); await w(.2); print("#  walked to %.1f m from the middle" % P().global_position.distance_to(L.m("vltin")))
	P().pack = []; for k in ["vlt_1", "vlt_2", "vlt_0"]:
		if not L.finds.has(k): continue
		aim(L.finds[k][1].global_position + Vector3.UP * .05); await w(.25); print("#  ", P().hud.l_prompt.text); await hold_(1.2)
	ok(P().pack.size() == 3, "packed %s" % str(P().pack)); ok(Salvage.taken.has("vault"), "remembered at the next checkpoint")
	await tp(L.m("vltin")); aim(L.m("vltout") + Vector3.UP * 1.5); await w(.2); ev("fwd", true); await w(1.6); ev("fwd", false); print("#  out again, %.1f m from the start" % P().global_position.distance_to(L.m("vltout")))
	var c := Creature.spawn(L.m("vltin") + Vector3(0, .1, 0), Creature.HUNT); c.target = L.m("vltout") + (L.m("vltout") - L.m("vltin")) * .7; await w(4); print("#  creature came out: %.1f m from the middle" % c.global_position.distance_to(L.m("vltin")))
func mission1() -> void: await go()
func mission2() -> void: await go()
func mission3() -> void: await go()
func mission4() -> void: await go()
