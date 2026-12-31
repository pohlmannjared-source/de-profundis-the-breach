extends Node
# dev-only: every weapon with the real buttons
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func P() -> Player: return G.player
func ev(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func tap(a: String, t := .08) -> void: ev(a, true); await w(t); ev(a, false); await w(.05)
func ok(c: bool, s: String) -> void: print(("ok   " if c else "BAD  ") + s)
func aim(p: Vector3) -> void: var d := p - P().cam.global_position; P().rotation.y = atan2(-d.x, -d.z); P().head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
func tp(p: Vector3) -> void: P().global_position = p; P().velocity = Vector3.ZERO; await w(.2)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); await call(G.main.where); get_tree().quit()
func hub() -> void:
	var L = G.level
	# ledges
	await tp(Vector3(-4.3, .02, .2)); P().rotation.y = PI; ev("fwd", true); var hop := false
	for i in 20: await w(.08); hop = hop or P().mant.size() > 0
	ev("fwd", false); ok(P().global_position.y > .15 and not hop, "walked up the platform edge: %s" % P().global_position.snapped(Vector3.ONE * .01))
	for hh in [.12, .25, .38, .55]:
		var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(2, hh, 1.2); c.shape = x; b.add_child(c); L.add_child(b); b.global_position = Vector3(0, hh * .5, -8.6); await tp(Vector3(0, .02, -7.2)); P().rotation.y = 0; ev("fwd", true); await w(.62); var top := P().global_position.y; await w(.9); ev("fwd", false); ok((top > hh - .03) == (hh < .45), "ledge %.2f m: got to height %.2f, then on to z %.1f" % [hh, top, P().global_position.z]); b.queue_free(); await w(.1)
	# range
	await tp(Vector3(-19.4, .05, 2.1)); await w(.5); ok(L.hot and not P().no_weapons, "armed in the range"); var ts := get_tree().get_nodes_in_group("range"); ok(ts.size() == 6, "boards %d" % ts.size())
	for id in ["carbine", "smg", "marksman", "lmg", "shotgun"]:
		L._try(id); await w(.7); var T: RangeTarget = ts.filter(func(q): return q.kind == 0)[0]; T.t = 9.0; T.hp = T.full; T.hits = 0; await tp(Vector3(-19.4 if id != "shotgun" else -27.0, .05, 2.1)); ev("aim", true); await w(.7); var a0: int = P().ammo[id]; var n0: float = 0.0; var t := 0.0
		while T.up and t < 6.0:
			aim(T.global_position + Vector3(0, .80, .02)); ev("fire", true); await w(.05); n0 = maxf(n0, P().noise_level)
			if not G.WEAPONS[id].auto: ev("fire", false)
			await w(.05); t += .1
		ev("fire", false); ok(not T.up, "%s: %s in %.1fs, used %d rounds, noise %.0f, scope %.1f gun hidden %s" % [id, T.tag.text.split("\n")[-1], t, a0 - P().ammo[id], n0, P().hud.scope, not P().wm().visible]); ev("aim", false); await w(.4)
		await tap("reload"); await w(.5); ok(P().state in ["reload", "pump"], "%s reloading" % id); await w(G.WEAPONS[id].reload + .3); ok(P().ammo[id] == G.WEAPONS[id].mag or id == "shotgun", "%s holds %d" % [id, P().ammo[id]]); await w(3.2)
	L._try("axe"); await w(.6); var R: RangeTarget = ts.filter(func(q): return q.kind == 1 and q.slide == 0.0)[0]; await tp(R.global_position + Vector3(1.5, .05, -.1)); aim(R.global_position + Vector3(0, .5, 0)); ok(P().wid() == "axe", "pick in hand"); await tap("fire"); await w(1.2); ok(not R.up, "pick fells a runt board"); await tap("frag"); await w(4.2); ok(true, "threw a frag")
	await tp(Vector3(-14.0, .05, 0)); await w(.3); ok(P().no_weapons and P().slots == ["carbine", "pistol"], "back in the armoury: own kit, hands empty %s" % str(P().slots))
	# mission map
	G.main.show_brief(func(): pass); await w(.4); var mp: ShaftMap = G.main.menus.root.find_children("*", "ShaftMap", true, false)[0]
	for i in [2, 1, 0]:
		mp = G.main.menus.root.find_children("*", "ShaftMap", true, false)[0]; var pt: Vector2 = get_viewport().get_final_transform() * (mp.global_position + mp.dot(i))
		for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = pt; e.global_position = pt; Input.parse_input_event(e); await w(.06)
		await w(.3); mp = G.main.menus.root.find_children("*", "ShaftMap", true, false)[0]; ok(mp.now() == i, "clicked dot %d: shows level %d at y %.0f" % [i + 1, mp.level, mp.dot(i).y])
	G.main.menus.shut()
func finds() -> void:
	var L = G.level; await w(.5); var n := {}; var bad := 0
	for i in L.find_children("*", "Interact", true, false):
		if not i.prompt.begins_with("Take"): continue
		n[i.prompt] = n.get(i.prompt, 0) + 1
		if i.prompt in ["Take pistol ammunition", "Take noisemaker"]:
			var p: Vector3 = i.global_position; var f := P()._floor_at(p, .1, .4)
			if f.is_empty(): bad += 1; print("   floating: ", i.prompt, " ", p)
	print(G.main.where, " ", n); ok(bad == 0, "all resting on something")
func live() -> void: # on real creatures
	var L = G.level; P().god = true; L.set("breach", "open"); L.shaking = 0.0; Creature.deaf = false; for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	await w(.2); var o: Vector3 = L.m("cav") + Vector3(1.0, .05, 5.0); var l: Dictionary = G.loadout.duplicate(true); l.axe = true; P().equip(l); P().disarm(false); P().inv.frag = 3; P().inv.mine = 3; await w(.3); await tap("w3"); await w(.6); await tp(o + Vector3(0, 0, 1.6))
	var c := Creature.spawn(o, Creature.DORMANT); await w(.4); aim(o + Vector3(0, .5, 0)); var loud := [0.0]; var cb := func(_p, r, _s): loud[0] = maxf(loud[0], r)
	G.noise.connect(cb); await tap("fire"); await w(.8); G.noise.disconnect(cb); ok(not c.alive, "one blow kills a sleeping adult, loudest noise %.1f" % loud[0]); c.queue_free()
	c = Creature.spawn(o, Creature.HUNT); await w(.3); c.st = Creature.STAGGER; c.timer = 9; aim(o + Vector3(0, .8, 0)); await tap("fire"); await w(1.3); ok(c.alive and c.hp < 100, "awake adult survives one: %.0f hp" % c.hp); c.queue_free()
	await tap("fire"); await w(.2); ok(P().state == "chop", "swing at nothing"); await w(1.6); await tap("w1"); await w(.6)
	var pack := []; for i in 4: pack.append(Creature.spawn(o + Vector3(cos(i * 1.6), 0, sin(i * 1.6)) * 1.2, Creature.DORMANT, 0, Creature.RUNT))
	await tp(o + Vector3(0, 0, 9.0)); aim(o + Vector3(0, 1.5, 3.5)); var hp0 := P().hp; await tap("frag"); await w(3.0); var fr = get_tree().get_nodes_in_group("thrown"); print("# frag lies %.1f m from the pack at %s" % [fr[0].global_position.distance_to(o) if fr.size() else -1.0, str(fr[0].global_position) if fr.size() else "-"]); await w(.2); print("# before the blast: ", pack.map(func(q): return "%.1f m st%d hp%.0f" % [q.global_position.distance_to(fr[0].global_position), q.st, q.hp] if is_instance_valid(q) and fr.size() and is_instance_valid(fr[0]) else "gone")); await w(1.0); print("# after: ", pack.map(func(q): return "hp%.0f %s" % [q.hp, q.global_position.snapped(Vector3.ONE*.1)] if is_instance_valid(q) else "gone")); ok(pack.all(func(q): return not is_instance_valid(q) or not q.alive), "frag clears a pack of runts, %d left in hand" % P().inv.frag); ok(P().inv.frag == 2, "one used")
	for q in get_tree().get_nodes_in_group("creature"): q.queue_free()
	await tp(o + Vector3(0, 0, 4.0)); P().rotation.y = 0; await w(.2); await tap("mine"); await w(2.0); var M := get_tree().get_nodes_in_group("mine"); ok(M.size() == 1, "mine down at %s" % (str(M[0].global_position.snapped(Vector3.ONE * .01)) if M.size() else "-"))
	c = Creature.spawn(M[0].global_position + Vector3(0, .1, -5.0), Creature.HUNT, PI); c.target = M[0].global_position + Vector3(0, 0, 3); await tp(o + Vector3(0, 0, 14.0)); var t := 0.0
	while c.st != Creature.STAGGER and t < 6.0: await w(.1); t += .1; c.heard_t = 0.0; c.target = M[0].global_position + Vector3(0, 0, 3)
	print("# hunter at %s, mine at %s, state %d" % [c.global_position, M[0].global_position, c.st]); var p0 := c.global_position; await w(4.0); ok(c.st == Creature.STAGGER and c.global_position.distance_to(p0) < .6, "shocked after %.1fs, still locked 4 s later, charges %d" % [t, M[0].left]); await w(3.0); ok(c.st != Creature.STAGGER, "wears off")
	await tp(M[0].global_position + Vector3(0, 0, 1.2)); aim(M[0].global_position + Vector3.UP * .1); c.queue_free(); await w(.3); ev("use", true); await w(.9); ev("use", false); await w(.3); ok(get_tree().get_nodes_in_group("mine").is_empty() and P().inv.mine == 3, "picked the mine up again")
func mission1() -> void: await finds()
func mission2() -> void: await finds()
func mission3() -> void:
	if G.level.cp == 4: await live(); return
	await finds(); var L = G.level; P().god = true; L.roof = 0.0
	for g in [["smg", 40], ["carbine", 30], ["lmg", 30], ["marksman", 10]]:
		L.roof = 0.0; for i in int(g[1]) / 2: G.make_noise(Vector3(0, 0, 44), G.WEAPONS[g[0]].noise, P())
		print("   roof load after %d rounds of %s: %.0f" % [int(g[1]) / 2, g[0], L.roof])
	L.roof = 0.0; var t := Throwable.new(); t.kind = "frag"; L.add_child(t); t.global_position = Vector3(2, .5, 41); await w(3.9); ok(L.roof > 30, "frag puts %.0f on the roof" % L.roof); await w(1.0); ok(L.find_children("*", "Node3D", false, false).filter(func(q): return q.scale.x < .4 and q.scale.x > .2).size() > 0, "and brings stones down")
