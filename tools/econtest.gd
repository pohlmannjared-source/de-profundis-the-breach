extends "res://tools/weptest.gd"
# dev-only: salvage, money, armoury prices, fitting station, second wind, with real input
func press(b: Control) -> void:
	var pt: Vector2 = get_viewport().get_final_transform() * b.get_global_rect().get_center()
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = pt; e.global_position = pt; Input.parse_input_event(e); await w(.06)
	await w(.1)
func btn(t: String) -> Button:
	for b in G.main.find_children("*", "Button", true, false): if b.is_visible_in_tree() and b.text.contains(t): return b
	return null
func click(t: String) -> void:
	var b := btn(t); if b == null: ok(false, "no button " + t); return
	await press(b)
func take(key: String, hold := 1.6) -> void:
	var L = G.level; var i: Interact = L.finds[key][0]; var p: Vector3 = i.global_position; var best := p + Vector3(0, .1, 1.3)
	for a in 12: # stand somewhere with a view of it
		var q := p + Vector3(cos(a * .52), 0, sin(a * .52)) * 1.15; var f := P()._floor_at(q, .5, 1.5)
		if f and P()._fits(f.position, 1.0) and P()._hit(f.position + Vector3.UP * 1.5, p + Vector3.UP * .1).is_empty(): best = f.position + Vector3.UP * .04; break
	await tp(best); aim(p); await w(.15); print("#  ", P().hud.l_prompt.text); ev("use", true); await w(hold); ev("use", false); await w(.2)
func put(k: String, v: int, at: Vector3) -> String: G.level._sal_drop(k, v, at); await w(.1); return "drop_%d" % Salvage.count
func hub() -> void:
	G.progress.cash = 0; G.progress.owned = []; G.progress.up = {"health": 0, "regen": 0, "carry": 0, "revive": 0, "loot": 0}; G.progress.sold = 0; G.progress.stash = [["fossil", 620], ["tape", 110], ["motor", 400]]; G.loadout = G.legal(G.DEFAULT.duplicate(true)); G.level._objective()
	ok(G.loadout.att.marksman.optic == "scope" and G.weight() < G.CAP, "starter kit %.1f kg" % G.weight()); var L = G.level
	await tp(L.m("desk") + Vector3(0, .05, -1.25)); aim(L.m("desk") + Vector3.UP * 1.1); await w(.2); print("#  ", P().hud.l_prompt.text); await tap("use"); await w(.5); ok(btn("SELL") != null, "trade screen opens at the counter")
	await click("Voice tape"); await click("SELL     "); ok(G.progress.cash == 110 and G.progress.stash.size() == 2, "sold one: %d" % G.progress.cash); await click("SELL ALL"); ok(G.progress.cash == 1130 and G.progress.stash.is_empty(), "sold the rest: %d" % G.progress.cash); await click("LEAVE")
	G.level._bench(); await w(.4); await click("WSP-9 Hush"); ok(G.loadout.primary == "carbine", "looking is not taking"); await click("BUY"); ok(G.loadout.primary == "smg" and G.progress.cash == 230 and G.own("smg"), "bought the SMG, %d left" % G.progress.cash); await click("DP-5"); await click("Suppressor"); var b := btn("BUY"); ok(b and b.disabled and G.loadout.att.carbine.muzzle == "none", "cannot afford the suppressor"); await click("PROTECTION"); await click("Heavy plates"); ok(int(G.loadout.armour) == 1, "plates not handed out"); await click("CONFIRM"); ok(P().slots[0] == "carbine", "loadout confirmed")
	G.progress.cash = 9000; await tp(L.m("fit") + Vector3(0, .05, 1.3)); aim(L.m("fit") + Vector3.UP * 1.2); await w(.2); print("#  ", P().hud.l_prompt.text); await tap("use"); await w(.4)
	for i in 5: # one of each, left to right
		var all := G.main.find_children("*", "Button", true, false).filter(func(q): return q.text.begins_with("FIT ")); await press(all[i if i < 4 else all.size() - 1])
	ok(G.progress.up.values() == [1, 1, 1, 1, 1] , "fitted %s, %d left" % [G.progress.up, G.progress.cash]); await click("LEAVE"); ok(P().hp == 115 and G.space() == 7 and G.cap() == 37, "115 health, 7 slots, 37 kg")
	var f := FileAccess.open(G.SAVE, FileAccess.WRITE); f.store_string(JSON.stringify({"progress": {"mission1": true, "mission2": true, "sel": 2}, "loadout": {"primary": "lmg", "att": {"lmg": {"optic": "scope"}}, "armour": 2}})); f.close()
	G.progress.owned = []; G.progress.cash = 0; G.loadout = G.DEFAULT.duplicate(true); G.load_save(); ok(G.loadout.primary == "lmg" and G.own("scope") and G.own("plates") and not G.own("smg") and G.progress.cash == 1400, "old save: keeps what it carried %s and is paid %d" % [G.progress.owned, G.progress.cash])
	G.save(); G.progress.cash = 5; G.load_save(); ok(G.progress.cash == 1400 and G.progress.owned.size() == 3, "saved and read back once only")
func mission1() -> void: await deep_()
func mission2() -> void: await deep_()
func mission3() -> void: await deep_()
func deep_() -> void:
	var L = G.level; for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	P().god = true; L.hoist.lever.enabled = false; P().riding = false; var bad := 0; var tot := 0; G.progress.up = {"health": 0, "regen": 0, "carry": 0, "revive": 1, "loot": 3}; P().heft()
	for k in L.finds:
		var p: Vector3 = L.finds[k][1].global_position; var f := P()._floor_at(p, .1, .4); tot += L.finds[k][3]; var near = L.finds.keys().filter(func(q): return q != k and L.finds[q][1].global_position.distance_to(p) < .3).size() + L._laid.filter(func(q): return q.distance_to(p) < .19 and q.distance_to(p) > .001).size()
		if f.is_empty() or near: bad += 1; print("#  placed badly: ", k, " ", L.finds[k][2], " ", p, " near ", near)
	ok(bad == 0 and L.finds.size() >= 13, "%d finds worth %s" % [L.finds.size(), Salvage.money(tot)])
	await tp(L.m("station") + Vector3(0, .1, 2)); if "cp" in L and L.cp == 0: pass
	var w0 := P().w_drop; var o: Vector3 = P().global_position + Vector3(1.4, .2, 1.0); var a := await put("tape", 100, o); await take(a); ok(P().pack == [["tape", 100]] and not L.finds.has(a), "took a tape")
	a = await put("motor", 400, o); await take(a); a = await put("fossil", 600, o); await take(a); ok(Salvage.used(P().pack) == 5 and P().w_drop > w0 + .2, "pack full, load %.2f -> %.2f" % [w0, P().w_drop])
	a = await put("core", 90, o); await take(a); ok(P().pack.size() == 3 and L.finds.has(a), "not worth swapping"); a = await put("jar", 220, o + Vector3(-1.2, 0, 0)); await take(a); ok(P().pack.any(func(q): return q[0] == "jar") and not P().pack.any(func(q): return q[0] == "tape") and L.finds.values().any(func(q): return q[2] == "tape"), "swapped the tape for the jar")
	var n0 = L.finds.size(); await tap("drop"); await w(.2); ok(P().pack.size() == 2 and L.finds.size() == n0 + 1, "K leaves the cheapest behind")
	var am: int = P().inv.mags_c; P().pick("mags_c", 1); ok(P().inv.mags_c == am + 2, "looter finds one more")
	# second wind
	P().god = false; P().hurt(500, P().global_position, true); await w(.4); ok(P().down and P().can_rise(), "down, but not out"); ev("use", true); await w(2.7); ev("use", false); ok(P().hp > 40 and not P().down and not P().frozen, "got up alone: %.0f" % P().hp)
	G.progress.up.regen = 1; P().hp = 20; P().calm_t = 9; await w(4.0); ok(P().hp > 21.5 and P().hp < 24, "slow recovery: %.1f after 3 s" % P().hp)
	# the end, and going back for it
	P().pack = [["fossil", 600], ["jar", 220]]; var at := P().global_position; P().hurt(500, at, true); await w(3.6); print("#  ", G.main.menus.root.find_children("*", "Label", true, false).map(func(q): return q.text)); await click("TRY AGAIN"); await w(2.0); L = G.level
	for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	P().god = true; P().riding = false; var bag = L.finds.keys().filter(func(q): return L.finds[q][2] == "bag"); ok(P().pack.is_empty() and bag.size() == 1 and L.finds[bag[0]][1].global_position.distance_to(at) < 1.5, "pack waits where I fell"); ok(not P().can_rise() and Salvage.risen, "no second second wind")
	await take(bag[0], 1.9); ok(Salvage.worth(P().pack) == 820 and L.hud.pins.is_empty(), "got it back: %s" % str(P().pack))
	G.main.show_debrief("TEST", "Done.", P().stats); await w(.3); ok(G.progress.stash.size() >= 2 and P().pack.is_empty(), "banked: %s" % str(G.progress.stash))
func mission4() -> void: await deep_()
