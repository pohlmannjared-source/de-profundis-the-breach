extends "res://tools/econtest.gd"
# dev-only: the things asked for in the map notes
func _go() -> void:
	var L = G.level; P().god = true; await w(.5); var bad := 0
	for q in L.find_children("*", "Interact", true, false):
		if q.prompt != "Read": continue
		var p: Vector3 = q.global_position - Vector3.UP * .06; if P()._floor_at(p, .1, .12).is_empty(): bad += 1; print("#  floating paper at ", p.snapped(Vector3.ONE * .1), " nearest mark ", L.L.marks.keys().reduce(func(a, b): return a if L.m(a).distance_to(p) < L.m(b).distance_to(p) else b))
	ok(bad == 0, "every paper lies on something")
	for q in L.L.bodies:
		var o = q[0]; var p: Vector3 = o.global_position; q[1].collision_layer = 0; var g := P()._floor_at(p, .4, .4); var b := ""
		if q[2] == "dead": var bk: Vector3 = -o.global_basis.z.normalized(); q[1].collision_layer = 0; var h := P()._hit(p + Vector3.UP * .6, p + Vector3.UP * .6 + bk * 1.2); b = "wall %.2f behind" % (h.position - p - Vector3.UP * .6).length() if h else "NOTHING BEHIND"; q[1].collision_layer = 1
		q[1].collision_layer = 1
		if g.is_empty() or b == "NOTHING BEHIND": bad += 1
		print("#  ", q[2], " ", p.snapped(Vector3.ONE * .1), " ", b, "  NO FLOOR %s" % str(P()._hit(p + Vector3.UP * .4, p + Vector3.DOWN * .4).get("normal")) if g.is_empty() else "")
	ok(bad == 0, "%d bodies, all resting on something" % L.L.bodies.size()); print("#  lockers %d, with something in %d; bunks with something %d" % [L.doors.size(), L.stash.size(), L.find_children("*", "Interact", true, false).filter(func(i): return i.prompt.begins_with("Take") and i.global_position.y > 1.3).size()])
	var full: Array = L.stash.keys().filter(func(k): return k.begins_with("lk")); var empty: Array = L.doors.keys().filter(func(k): return not L.stash.has(k))
	for k in [empty[0]] + full.slice(0, 3):
		var i: Interact = L.find_children("*", "Interact", true, false).filter(func(q): return q.key == k)[0]; var f: Vector3 = i.global_position + L.doors[k][1].global_basis.z.normalized() * .75; f.y = L.doors[k][1].global_position.y + .05; await tp(f); aim(i.global_position); await w(.15); print("#  ", P().hud.l_prompt.text); ev("use", true); await w(.7); ev("use", false); await w(.7); ok(absf(L.doors[k][0].rotation.y) > 1.7, "door open"); print("#  ", P().hud.l_toast.text if P().hud.toast_t > 0 else "", " -> ", L.stash.get(k, []))
		if L.stash.has(k): aim(L.doors[k][1].to_global(Vector3(-.42 + L.doors[k][2] * .42, 1.45, 0))); await w(.2); var t: String = P().hud.l_prompt.text; ok(t.contains("ake"), "reach in: " + t); await tap("use"); await w(.2)
func mission1() -> void:
	if G.level.cp < 5: await _go(); return
	var L = G.level; P().god = true; var t0: float = P().stats.time; await w(.5); print("#  in the cracks: ", L.cracks.map(func(c): return c[1].size()), " visible creatures within 15 m: ", get_tree().get_nodes_in_group("creature").filter(func(c): return c.global_position.distance_to(P().global_position) < 15 and P()._hit(P().global_position + Vector3.UP * 1.6, c.global_position + Vector3.UP * .5).is_empty()).size())
	for q in L.cracks.duplicate():
		var c: Creature = q[1][0]; var inn: Vector3 = c.global_position; var t := 0.0
		while c.held and t < 30.0: await w(.1); t += .1
		var tr: float = P().stats.time - t0; t = 0.0
		while c.st == Creature.SCRIPT and t < 12.0: await w(.1); t += .1
		ok(c.global_position.distance_to(L.m("co%d" % q[0])) < 4.0, "crack %d: first stirs %.0f s after landing, out %.1f s later at %s" % [q[0], tr, t, c.global_position.snapped(Vector3.ONE * .1)])
func mission2() -> void: await _go()
func mission3() -> void: await _go()
func mission4() -> void: await _go()
