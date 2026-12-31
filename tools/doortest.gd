extends "res://tools/econtest.gd"
# dev-only: every automatic door is shut and solid with nobody near, opens for an operator and for a creature in time not to slow them, and shuts again; the strongroom door; shelves
var heard := 0
func _go() -> void:
	var L = G.level; P().god = true; for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	L.hoist.lever.enabled = false; P().riding = false; G.noise.connect(func(_p, r, _s): heard += 1 if is_equal_approx(r, AutoDoor.LOUD) else 0)
	if L.id == "mission1":
		var d0: AutoDoor = L.L.tags["auto"][0].get_children().filter(func(q): return q is AutoDoor)[0]
		if not L.power: ok(d0.k == 1.0, "no power: stands open"); L._power_on(true)
	if L.id == "mission2": L.survivor.order(false); L.survivor.global_position = L.m("teo") + Vector3.UP * .1
	await w(4.0); var map: RID = L.get_world_3d().navigation_map
	for g in L.L.tags["auto"]:
		Creature.deaf = false
		var d: AutoDoor = g.get_children().filter(func(q): return q is AutoDoor)[0]; var f: Vector3 = g.global_basis.z; var o: Vector3 = g.global_position; var nm := str(o.snapped(Vector3.ONE * .1))
		for s in [1.0, -1.0]:
			for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
			var a := NavigationServer3D.map_get_closest_point(map, o + f * s * 4.6); await tp(a + Vector3.UP * .1)
			if a.distance_to(o) < AutoDoor.NEAR + .2: a = o + f * s * 3.4 + Vector3.UP * .1; await tp(a)
			await w(2.6); var sd: Vector3 = g.global_basis.x * .3 + Vector3.UP * 1.2; var solid := not P()._hit(o + f * s + sd, o - f * s + sd).is_empty(); var shut := d.k < .02; heard = 0; var t := 0.0; ev("fwd", true); ev("sprint", true)
			while t < 4.0 and (P().global_position - o).dot(f * s) > -1.0:
				if (P().global_position - o).dot(f * s) > .6: aim(o + Vector3.UP * 1.5)
				await w(.05); t += .05
			ev("fwd", false); ev("sprint", false); ok(shut and solid and t < 3.0 and heard > 0, "%s from %+d: shut %s solid %s, through in %.1f s, heard %d" % [nm, int(s), shut, solid, t, heard])
		for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
		P().global_position = L.m("start") + Vector3.UP * .2; P().velocity = Vector3.ZERO; await w(2.5); ok(d.k < .02, nm + " shuts again")
		var A := NavigationServer3D.map_get_closest_point(map, o + f * 3.6); var B := NavigationServer3D.map_get_closest_point(map, o - f * 3.6); var c: Creature = Creature.spawn(A + Vector3.UP * .1, Creature.HUNT, 0.0); c.hole = []; c.target = B; c.heard_t = 0.0; var tt := 0.0
		while tt < 8.0 and (c.global_position - o).dot(f) > -.9: await w(.1); tt += .1; Creature.deaf = false; c.st = Creature.HUNT; c.target = B; c.heard_t = 0.0
		if tt >= 5.0: print("#  ", c.global_position, " st ", c.st, " to ", B, " path ", NavigationServer3D.map_get_path(map, c.global_position, B, true), " deaf ", Creature.deaf, " vel ", c.velocity)
		ok(tt < 5.0, "%s creature through in %.1f s, ends at %.1f" % [nm, tt, (c.global_position - o).dot(f)]); c.queue_free()
	if L.L.tags.has("teovault"):
		var g: Node3D = L.tag("teovault"); var o := g.global_position; var f := g.global_basis.z; P().global_position = o + f * 4.0 + Vector3.UP * .1; await w(.3); var h := P()._hit(o + f + Vector3.UP * 1.2, o - f + Vector3.UP * 1.2)
		if not L.radio.open: ok(not h.is_empty(), "strongroom shut"); L.radio.swing(); await w(5.0)
		ok(P()._hit(o + f + Vector3.UP * 1.2, o - f + Vector3.UP * 1.2).is_empty(), "strongroom open"); ev("fwd", true); aim(o - f * 3.0 + Vector3.UP * 1.5); var t := 0.0
		while t < 5.0 and (P().global_position - o).dot(f) > -1.5: await w(.05); t += .05
		ev("fwd", false); ok(t < 5.0, "walked into the radio room in %.1f s" % t)
	# shelves: every gap really is clear and has a board under it
	for g in L.L.found.get("shelves", []):
		for s in Shelves.SLOTS[g.get_meta("layout")]:
			var p: Vector3 = g.to_global(Vector3(s[0], s[1], s[2])); var h := P()._hit(p + Vector3.UP * .22, p + Vector3.DOWN * .1); var side := 0
			for q in [Vector3(.15, .08, 0), Vector3(-.15, .08, 0), Vector3(0, .08, .15), Vector3(0, .08, -.15)]: if P()._hit(p + Vector3.UP * .08, g.to_global(Vector3(s[0], s[1], s[2]) + q)): side += 1
			ok(not h.is_empty() and absf(h.position.y - p.y) < .02 and side <= 1, "%s gap %.2f %.2f: board at %+.3f, crowded %d" % [g.get_meta("layout"), s[0], s[1], h.position.y - p.y if h else 9.0, side])
func mission1() -> void: await _go()
func mission2() -> void: await _go()
func mission3() -> void: await _go()
