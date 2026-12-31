extends "res://tools/econtest.gd"
# dev-only: sidearms you swing, on real infected; and what they can see
func clear() -> void:
	for q in get_tree().get_nodes_in_group("creature"): q.queue_free()
	await w(.2)
func one(p: Vector3, st := Creature.STAGGER) -> Infected: var c: Infected = G.level.staff(p, {"look": 0, "face": PI}); await w(.15); c.st = st; c.timer = 60.0; return c
func mission4() -> void:
	var L = G.level; P().god = true; await w(4.0); P().hud.card(""); G.main.unpause(); var o := Vector3(3.0, .1, 104.0); var me := o + Vector3(0, 0, 1.45)
	for id in ["machete", "wrench", "fireaxe"]:
		await clear(); P().take_side(id); P().select(P().slots.find(id)); await w(1.0); ok(P().wid() == id, "%s in hand" % id)
		for hv in [false, true]:
			await clear(); var c := await one(o); await tp(me); var n := 0; var t := 0.0; var h0: float = c.hp
			while c.alive and n < 12:
				P().wind = 100.0; aim(c.global_position + Vector3(0, 1.15, 0)); if c.st != Creature.STAGGER: c.st = Creature.STAGGER
				await tp(c.global_position + Vector3(0, .05, 1.45)); aim(c.global_position + Vector3(0, 1.15, 0)); c.timer = 60.0; await tap("fire", .55 if hv else .05); n += 1; await w(float(G.WEAPONS[id].dur) * (1.4 if hv else 1.0)); t += float(G.WEAPONS[id].dur) * (1.4 if hv else 1.0) + (.5 if hv else .05); await tp(me)
			ok(not c.alive, "%s %s, body: %d blows, %.1f s, from %.0f hp, arm gone %s" % [id, "heavy" if hv else "quick", n, t, h0, c.lost])
		await clear(); var a := await one(o); await tp(me); var k := 0
		while not a.lost and a.alive and k < 8:
			await tp(a.global_position + Vector3(0, .05, 1.45)); aim(a.to_global(Vector3(.43, 1.0, -.2))); P().wind = 100.0; a.timer = 60; a.st = Creature.STAGGER; await tap("fire"); k += 1; await w(float(G.WEAPONS[id].dur) + .1)
		print("#  %s at the arm: gone %s after %d, alive %s, hp %.0f" % [id, a.lost, k, a.alive, a.hp])
		await clear(); var h := await one(o, Creature.HUNT); h.target = me; h.global_position = o; await tp(me); aim(h.global_position + Vector3(0, 1.55, 0)); P().wind = 100.0; await tap("fire", .55); await w(.75); print("#  %s heavy to the head: state %s alive %s hp %.0f timer %.1f up %.1f" % [id, h.st, h.alive, h.hp, h.timer, h.ir.up])
		await clear(); var p1 := await one(o + Vector3(-.45, 0, 0)); var p2 := await one(o + Vector3(.45, 0, 0)); await tp(me); aim(o + Vector3(0, 1.1, 0)); var f0 := p1.hp + p2.hp; await tap("fire"); await w(1.0); print("#  %s between two: lost %.0f and %.0f" % [id, f0 * .5 - p1.hp, f0 * .5 - p2.hp])
	P().wind = 100; for i in 9: await tap("fire"); await w(1.05)
	print("#  breath after nine axe swings %.0f" % P().wind)
	L.L.set_group("power", false); L.L.set_group("always", false)
	for q in [[true, false, "torch, standing"], [false, false, "dark, standing"], [false, true, "dark, crouched"]]:
		for d in [2.6, 6.0, 14.0]:
			await clear(); await tp(o + Vector3(0, 0, -7)); P().torch_on = q[0]; ev("crouch", true); await w(.05); ev("crouch", false); await w(.05)
			if (P().height < 1.3) != q[1]: await w(.5)
			if (P().height < 1.3) != q[1]: await tap("crouch"); await w(.6)
			var c: Infected = G.level.staff(P().global_position + Vector3(0, 0, d), {"face": 0.0, "roam": .1}); c.pause = 99; c.beat = [c.global_position]; aim(c.global_position + Vector3.UP * 8); var t := 0.0
			while c.st != Creature.HUNT and t < 4.0: await w(.1); t += .1
			print("#  %s at %.1f m (height %.2f, lit %s): %s" % [q[2], d, P().height, L.lit(P().global_position + Vector3.UP), "seen after %.1f s" % t if c.st == Creature.HUNT else "not seen"])
	await clear(); P().god = false; P().hp = 100; var c := await one(o, Creature.HUNT); await tp(me); var t2 := 0.0
	while P().hp > 0 and t2 < 20 and not P().down: await w(.1); t2 += .1; c.target = P().global_position
	print("#  one infected kills somebody standing still in %.1f s" % t2)
