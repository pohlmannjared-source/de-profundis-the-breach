extends "res://tools/econtest.gd"
# dev-only: do they work together? and do the other new things hold
func hid(c: Creature) -> bool: return not P()._hit(P().global_position + Vector3.UP * 1.5, c.global_position + Vector3.UP * .7).is_empty()
func round_(spots: Array, me: Vector3, walk: Vector3) -> void:
	Pack.last = -99.0; Pack.heard = []; P().god = true; for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	await w(.2); await tp(me); var cs := []; for s in spots: cs.append(Creature.spawn(s + Vector3.UP * .1, Creature.WANDER)); cs[-1].roam = 1.0
	await w(.5); G.make_noise(me, 12.0, P()); await w(.3); G.make_noise(me + walk.normalized() * 3.0, 30.0, P()); await w(.4)
	var names := ["DORMANT", "WANDER", "LISTEN", "HUNT", "ATTACK", "STAGGER", "DEAD", "SCRIPT", "CLIMB", "FLANK", "AMBUSH"]; print("#  calls ", Pack.calls, "  parts: ", cs.map(func(c): return names[c.st])); var fl := cs.filter(func(c): return c.st == Creature.FLANK); ok(fl.size() >= 1 and fl.size() < cs.size(), "%d go round, %d keep coming" % [fl.size(), cs.size() - fl.size()])
	var t := 0.0
	while t < 17.0 and fl.any(func(c): return c.st == Creature.FLANK): await w(.25); t += .25
	for c in fl: print("#  after %.1f s: %s at %.1f m, hidden %s, stands %.1f m from its spot" % [t, names[c.st], c.global_position.distance_to(P().global_position), hid(c), c.global_position.distance_to(c.target)])
	var wait_ := fl.filter(func(c): return c.st == Creature.AMBUSH); ok(wait_.size() > 0 and wait_.any(func(c): return hid(c)), "waiting out of sight: %d" % wait_.size())
	if wait_.size(): var c: Creature = wait_[0]; G.make_noise(P().global_position, 5.0, P()); await w(.3); ok(c.st == Creature.AMBUSH, "a quiet step does not flush it"); Creature.deaf = false; var np := c.global_position + (P().global_position - c.global_position).normalized() * 2.0; print("#  wall in the way of the second noise east: ", not P()._hit(c.global_position + Vector3.UP * .7, c.global_position + Vector3(2, .7, 0)).is_empty()); G.make_noise(np, 8.0, P()); await w(.2); ok(c.st == Creature.HUNT, "springs when you are close (deaf %s)" % Creature.deaf); 
func mission3() -> void:
	var L = G.level; if L.hoist: P().riding = false
	Creature.deaf = false; L.set("roof", 0.0); await round_([Vector3(8, 0, 36), Vector3(-8, 0, 36), Vector3(3, 0, 52), Vector3(-6, 0, 50)], Vector3(0, .1, 40), Vector3(0, 0, 1)); await round_([Vector3(-40, 0, 66), Vector3(-50, 0, 58), Vector3(-44, 0, 70)], Vector3(-44, .1, 55), Vector3(0, 0, 1))
	var c := Creature.spawn(Vector3(-44, .1, 60), Creature.LISTEN); c.target = c.global_position; c.timer = .2; var ps := [c.global_position]; await tp(Vector3(-30, .1, 56)); for i in 12: await w(1.0); ps.append(c.global_position.snapped(Vector3.ONE * .1))
	ok(c.looked == 2 or c.st == Creature.HUNT, "searches: looked in %d places, moved %.1f m" % [c.looked, ps[0].distance_to(ps[-1])])
func mission2() -> void:
	var L = G.level; await w(1); P().god = true; for d in [0, 1, 2]:
		if d: L._sluice(d - 1, false); await w(19.0)
		await tp(Vector3(-37, -1.4, 38)); await w(.4); await tp(Vector3(38, -2.3, 34)); await w(.4); print("#  gates open %d, drums at %s" % [d, L.drums.map(func(q): return "%.2f" % (q[0].global_position + q[0].global_basis.y * .43).y)])
	for i in 3: var g: Node3D = L.tag("gate%d" % (i + 1)); var o: Vector3 = g.global_position + Vector3.UP * 1.6; var into: Vector3 = [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0)][i]; var h := P()._hit(o + into * .9 + Vector3(0, .05, .11), o + into * 6.0 + Vector3(0, .05, .11)); print("#  behind gate %d: solid after %.1f m" % [i + 1, (h.position - o).length() if h else 99])
func hub() -> void:
	var L = G.level
	for i in 4:
		await tp(L.m("cab%d" % (i + 1)) + Vector3.UP * .05); var ok_: bool = P()._fits(P().global_position, 1.7); P().rotation.y = 0; ev("fwd", true); await w(1.3); ev("fwd", false); ok(ok_ and P().global_position.z < 13.0, "cabin %d: room to stand, walks out to z %.1f, plate %s" % [i + 1, P().global_position.z, L.plates[i][0].text])
	await tp(L.m("ammo") + Vector3(-.9, -.5, .7)); await w(.4); P().ammo.carbine = 3; aim(L.m("ammo") + Vector3.UP * .1); await w(.2); print("#  ", P().hud.l_prompt.text); await tap("use"); ok(P().ammo.carbine == 30, "magazines filled")
func tutorial() -> void:
	for q in ["bat", "bat2", "bat3", "bat4"]: var h := P()._hit(G.level.m(q) + Vector3.UP * .15, G.level.m(q) + Vector3.DOWN * 2.0); print("#  %s rests %.2f m above what is under it" % [q, G.level.m(q).y - h.position.y if h else 99.0])
	ok(P().no_weapons, "no weapon yet"); P().inv.rebreather = false; P().god = false; await tp(G.level.m("gasc")); P().o2 = 5.0; var mx := 0.0; for i in 30: await w(.1); mx = maxf(mx, P().hud.burn)
	ok(mx > .7, "corners pulse while it hurts: %.2f, hp %.0f" % [mx, P().hp])
func mission4() -> void:
	var L = G.level; P().god = true; if L.hoist: P().riding = false
	var up := func() -> int: return get_tree().get_nodes_in_group("creature").filter(func(c): return not c.drowsy).size()
	if L.cp != 1: return
	await w(2.0); ok(up.call() == 0, "all asleep: %d" % get_tree().get_nodes_in_group("creature").size())
	await tp(L.m("records")); P().velocity = Vector3.ZERO; for i in 8: G.make_noise(P().global_position, 2.4, P()); await w(.5)
	print("#  8 walking steps on carpet in the middle of Records: %d awake" % up.call()); for i in 8: G.make_noise(P().global_position, 6.0, P()); await w(.4)
	print("#  8 sprinting steps on carpet: %d awake" % up.call())
	await tp(L.m("t1")); L._cover(0, 55.0); await w(3.0); for i in 18: G.make_noise(L.m("t1"), 17.0, L); await w(1.4)
	var a: int = up.call(); print("#  a whole copy with the fans on: %d awake" % a); L.on[0] = .01; await w(1.0); for i in 18: G.make_noise(L.m("t1"), 17.0, L); await w(1.4)
	ok(up.call() > a, "the same copy without them: %d awake" % up.call()); await w(30.0); print("#  half a minute of quiet later: %d awake" % up.call()); G.make_noise(P().global_position, 75.0, P()); await w(1.0); ok(up.call() > 20, "one rifle shot: %d awake" % up.call())
