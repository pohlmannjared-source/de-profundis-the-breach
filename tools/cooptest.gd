extends Node
# dev-only: one member of a co-op squad. args: coop role=host n=3 | coop role=join addr=127.0.0.1 name=MOLE idx=1
var bad := 0
var role := "host"
var n := 3
var idx := 0
var addr := "127.0.0.1"
var t0 := 0
func arg(k: String, d: String) -> String:
	for x in OS.get_cmdline_user_args(): if x.begins_with(k + "="): return x.substr(k.length() + 1)
	return d
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func P() -> Player: return G.player
func L(): return G.level
func say(s: String) -> void: print("[%s %5.1f] %s" % [G.appearance.callsign, (Time.get_ticks_msec() - t0) * .001, s])
func ok(c: bool, s: String) -> void:
	say(("ok   " if c else "BAD  ") + s)
	if not c: bad += 1
func till(c: Callable, mx: float, what: String) -> bool:
	var t := 0.0
	while t < mx:
		if (not Net.on or Net.mates.is_empty() or (is_instance_valid(G.level) and is_instance_valid(G.player))) and c.call(): ok(true, what + "  (%.1fs)" % t); return true
		await w(.1); t += .1
	ok(false, "TIMED OUT: " + what); return false
func ev(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func tp(p: Vector3) -> void: P().global_position = p + Vector3.UP * .06; P().velocity = Vector3.ZERO
func find(txt: String) -> Interact:
	for i in L().find_children("*", "Interact", true, false): if i.enabled and i.prompt.to_lower().contains(txt): return i
	return null
func lockers() -> void: ## one in each cabin, mine opens, my look reaches the others
	await w(1.0); var q: Array = L().find_children("*", "Interact", true, false).filter(func(i): return i.prompt.begins_with("Your locker")); var open := q.map(func(i): return i.gate.call() == ""); ok(q.size() == 4 and open.count(true) == 1 and open[idx], "four lockers, only mine opens: %s" % str(q.map(func(i): return i.gate.call())))
	q[idx].prompt = "My own locker"; tp(Vector3(q[idx].global_position.x - .35, 0, 15.6)); await w(.4); if idx == 1: G.appearance.helmet = (int(G.appearance.helmet) + 1) % 3; G.appearance.accent = 4
	ok(await use("my own locker"), "used it"); await w(.6); var ui: Array = G.main.get_children().filter(func(x): return x is OperatorUI); ok(ui.size() == 1, "the wardrobe opens")
	if ui.size() > 0: ui[0].closed.emit(); if is_instance_valid(ui[0]): ui[0].queue_free()
	await w(1.4); ok(not P().ui, "back in the cabin")
	if idx == 0: await till(func(): return int(Appearance.decode(Net.roster[Net.roster.keys()[1]].app).accent) == 4, 15, "the new look of BRAVO arrived")
func use(txt: String) -> bool: ## stand by it, look at it, hold the real F key
	var i := find(txt)
	if i == null: ok(false, "nothing to use: " + txt); return false
	for r in [1.0, 1.4, .7, 1.8]:
		for a in 16:
			var c := i.global_position + Vector3(cos(a * TAU / 16) * r, 0, sin(a * TAU / 16) * r); var f := P()._floor_at(c, .3, 3.0)
			if f.is_empty() or not P()._fits(f.position + Vector3.UP * .03, 1.6): continue
			tp(f.position); await w(.12); var d := i.global_position - P().cam.global_position; P().rotation.y = atan2(-d.x, -d.z); P().head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length()); await w(.12)
			if P().focus != i or i.why_not() != "": continue
			ev("use", true); await w(i.hold + .35); ev("use", false); await w(.1); return true
	ok(false, "no spot to use: %s (%s)" % [txt, i.why_not()]); return false
func obj() -> String: return L().hud.l_obj.get_parsed_text().split("\n")[0]
var hist := {}
var recs := {}
func _process(_d: float) -> void:
	if is_instance_valid(G.level) and G.level is Mission and G.level.hud:
		hist[obj()] = 1; recs[mini(2, G.level.rec_by)] = 1
		if G.level.rec_by == 0 and recs.has(2): recs["put"] = 1
func objective(s: String, mx := 60.0) -> bool: return await till(func(): return hist.keys().any(func(k): return k.contains(s.to_upper())), mx, "objective " + s)
func mate(name_: String) -> Squadmate:
	for m in Net.mates.values(): if m.card.name == name_: return m
	return null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; t0 = Time.get_ticks_msec(); role = arg("role", "host"); n = int(arg("n", "3")); idx = int(arg("idx", "0")); addr = arg("addr", "127.0.0.1"); await w(1.0)
	get_tree().create_timer(float(arg("max", "420"))).timeout.connect(func(): say("GAVE UP at " + (obj() if G.level and G.level is Mission else G.main.where)); get_tree().quit())
	G.appearance = Appearance.random(idx + 5); G.appearance.callsign = ["ALPHA", "BRAVO", "CHARLIE", "DELTA"][idx]; G.appearance.accent = 2; G.loadout = G.DEFAULT.duplicate(true); G.loadout.primary = ["carbine", "shotgun", "shield", "carbine"][idx]
	if arg("plan", "") == "ui": await ui(); say("DONE bad=%d" % bad); get_tree().quit(); return
	if role == "host": ok(Net.host_game() == "", "hosting"); G.main.go("hub")
	else: await w(2.0 * idx); Net.join(addr)
	await till(func(): return G.level is Hub and L().up and Net.roster.size() == n and Net.mates.size() == n - 1 and Net.mates.values().all(func(m): return m.got and m.here and m.visible), 60, "all %d together in the hub" % n)
	var cols := {}; for r in Net.roster.values(): cols[Appearance.decode(r.app).accent] = 1
	ok(cols.size() == n, "everyone has their own colour: %s" % str(cols.keys())); await w(1.0); ok(Net.mates.values().all(func(m): return m.global_position.distance_to(P().global_position) > .4 and m.wpn == ""), "standing apart, hands empty")
	if arg("plan", "") == "quiet": await quiet_(); say("DONE bad=%d" % bad); await w(1.0); get_tree().quit(); return
	if arg("plan", "") == "deep": await deep(); say("DONE bad=%d" % bad); await w(1.0); get_tree().quit(); return
	await hub_part("mission1", 0)
	await till(func(): return G.level is Mission and Net.mates.size() == n - 1, 60, "in the mission with %d squadmates" % (n - 1)); P().god = arg("god", "1") == "1"
	if arg("plan", "") == "haul": await haul()
	elif arg("plan", "") == "rough": await rough()
	elif arg("plan", "") == "vault": await vaultp()
	else: await play()
	say("DONE bad=%d" % bad); await w(1.0); get_tree().quit()

func hub_part(mid: String, i: int) -> void: ## host picks at the table, somebody changes clothes, everyone gets in the cage, a client pulls the lever
	var i0 := idx; tp(Vector3(-3.0 + i0 * 1.3, 0, -3.4)); await w(1.2)
	for m in Net.mates.values(): ok(absf(m.global_position.z + 3.4) < .4, "%s seen at the table %s" % [m.card.name, m.global_position.snapped(Vector3.ONE * .1)])
	if idx == 0:
		await use("mission briefing"); await w(.3); ok(G.main.menus.root.get_child_count() > 0, "briefing open"); await dot(i); await click("ACCEPT")
	await till(func(): return L().order == i, 15, "everyone has mission %d: %s" % [i + 1, obj()])
	if idx == 1:
		G.appearance.helmet = (int(G.appearance.helmet) + 1) % 3; G.loadout.primary = "carbine"; Net.update_card(); await w(1.0); L()._brief(); await w(.3); ok(G.main.menus.root.get_child_count() > 0, "a client can read the briefing"); await click("CLOSE")
	else: await till(func(): return mate("BRAVO") and mate("BRAVO").card.load.primary == "carbine" and mate("BRAVO").got, 15, "BRAVO changed kit")
	await w(2.0); if idx != n - 1: tp(Vector3([.7, 0, -.7, .4][idx], .05, -14.6 + [.2, .5, .6, .9][idx]))
	await w(1.0)
	if idx == 0: ok(L()._lever().begins_with("Waiting"), "lever: " + L()._lever())
	await w(.8); if idx == n - 1: tp(Vector3(.4, .05, -14.7))
	await w(1.2); if idx == n - 1: aim(L().hoist.lever.global_position); await w(.2); ev("use", true); await w(1.3); ev("use", false)
	await till(func(): return G.main.where == mid or L().get("going"), 10, "the hoist is leaving"); var y := P().global_position.y if G.main.where == "hub" else 0.0; await w(3.4); if G.main.where == "hub": ok(P().global_position.y < y - .4, "riding down %.1f" % P().global_position.y)

func play() -> void:
	await till(func(): return Net.mates.values().all(func(m): return m.got), 30, "see everyone"); var ps := [P().global_position]; for m in Net.mates.values(): ps.append(m.global_position)
	var mind := 9.0; for a in ps.size(): for b in a: mind = minf(mind, ps[a].distance_to(ps[b]))
	ok(mind > .4, "not standing inside each other: %.2f" % mind); await w(4.0); var y0 := P().global_position.y; ok(Net.mates.values().all(func(m): return absf(m.global_position.y - P().global_position.y) < .5), "riding together: me %.2f, them %s" % [y0, str(Net.mates.values().map(func(m): return snappedf(m.global_position.y, .01)))])
	await objective("Restore", 60); tp(Vector3([0.0, .9, -.9, 0.0][idx], 0, 5.0 + idx)); await w(1.5)
	for m in Net.mates.values(): var i: int = ["ALPHA", "BRAVO", "CHARLIE", "DELTA"].find(m.card.name); ok(m.global_position.distance_to(Vector3([0.0, .9, -.9, 0.0][i], 0, 5.0 + i)) < .35, "%s is where they should be: %s" % [m.card.name, m.global_position.snapped(Vector3.ONE * .01)])
	# walk with the real keys; the others must see it
	P().face(Vector3(P().global_position.x, 0, 30)); ev("fwd", true); await w(1.0)
	var mv := Net.mates.values().filter(func(m): return m.op.move.length() > 1.0).size(); ok(mv == n - 1, "%d of %d squadmates seen walking" % [mv, n - 1]); await w(.5); ev("fwd", false)
	await w(6.0); tp(Vector3(.4 * idx, 0, 21.5)); await w(1.0); tp(L().m("j1") + Vector3(.6 * idx, 0, 0)); await w(2.0)
	var cr := get_tree().get_nodes_in_group("creature"); ok(cr.size() > 0, "creatures here: %d at %s" % [cr.size(), str(cr.map(func(c): return c.global_position.snapped(Vector3.ONE * .1)))])
	# one finds the fuse, another starts the generator
	tp(L().m("gen") + Vector3(2.0 + .5 * idx, 0, .4)); await objective("Find a fuse", 15)
	if idx == 1: tp(L().m("pump")); await w(.3); await use("take the fuse")
	await till(func(): return L().fuse and L().cp == 1, 12, "fuse for everyone")
	if idx == n - 1: await use("generator")
	await till(func(): return L().power, 15, "power on for everyone"); await objective("Bulkhead", 15)
	# gunfire on a creature from each machine
	await w(6.0); var c: Creature = null
	for q in get_tree().get_nodes_in_group("creature"): if c == null or q.global_position.distance_to(P().global_position) < c.global_position.distance_to(P().global_position): c = q
	if c and idx == 1: c.bullet(20.0, c.global_position + Vector3.UP, Vector3.FORWARD, null); await w(.6); ok(c.rig.alert > 0 or not c.alive, "creature reacts to a client's shot")
	if idx == n - 1: await use("turn the wheel")
	await till(func(): return L().blast.open, 25, "bulkhead open for everyone"); await objective("Survey", 15)
	# someone goes down and is helped up
	tp(L().m("camp") + Vector3(.7 * idx, 0, 0)); await w(1.5)
	if idx == 1: P().god = false; P().hurt(500, P().global_position + Vector3.FORWARD, true); await w(.3); ok(P().down and not L().over, "I am down, the mission goes on"); await till(func(): return not P().down, 25, "got back up"); ok(P().hp > 20, "hp %.0f" % P().hp); P().god = true
	elif idx == 0:
		await till(func(): return mate("BRAVO").down, 10, "see BRAVO down"); await w(.5); await use("get bravo"); await till(func(): return not mate("BRAVO").down, 6, "BRAVO is up")
	else: await w(9.0)
	await w(3.0); tp(L().m("log2")); await objective("Kilo's rope", 20)
	if idx == 0: await use("release the winch")
	await till(func(): return L().roped, 15, "rope down for everyone"); await objective("Drill", 10); await w(1.0); tp(L().m("rap_top")); await w(.3)
	if idx != 0: await use("clip onto"); await w(.3); ok(P().rope.size() > 0, "on the rope"); ev("back", true); ev("sprint", true); await w(9.0); ev("back", false); ev("sprint", false); ok(P().global_position.y < -14, "down the rope %.1f" % P().global_position.y)
	else: await till(func(): return Net.mates.values().any(func(m): return m.rope.size() > 0), 10, "see someone on the rope"); await w(9.0); tp(L().m("rap_bot") + Vector3(1.2, 0, 0))
	await objective("Recorder", 20); await w(.5)
	tp(L().m("cradle") + Vector3(-.8 - .5 * idx, 0, 0)); await objective("The nest", 15); await w(1.0); var kinds := {}; for q in get_tree().get_nodes_in_group("creature"): kinds[q.kind] = kinds.get(q.kind, 0) + 1
	ok(kinds.has(1) and kinds.has(2), "adults, runts and the matriarch on this machine: %s" % str(kinds)); tp(L().m("nest"))
	# a client finds the recorder, puts it down, the host picks it up
	if idx == 1: await use("recorder"); await till(func(): return P().carrying != null, 4, "I have the recorder"); await w(1.0); P().head.rotation.x = .3; await w(.2); ev("use", true); await w(.15); ev("use", false); await till(func(): return P().carrying == null, 4, "put it down")
	else: await till(func(): return recs.has(2), 25, "see BRAVO carry it"); await till(func(): return recs.has("put"), 12, "see it put down at %s" % str(L().tag("recorder").global_position))
	await w(.8)
	if idx == 0: await use("recorder"); await till(func(): return P().carrying != null, 4, "host picked it up"); await w(3.0); tp(L().m("rap_top") + Vector3(-1, 0, 0))
	else: await till(func(): return recs.has(1), 15, "see the host carry it"); await w(3.0); tp(L().m("rap_top") + Vector3(-1.2 - idx * .5, 0, .4))
	await till(func(): return L().cp >= 6, 20, "checkpoint 6 on every machine"); tp(L().m("camp")); await objective("Find another", 30); ok(L().byp.is_empty(), "fissure open"); await w(1.0); P().mask_on = true; tp(L().m("crawl")); await w(2.0); tp(L().m("exit") + Vector3(0, 0, .5 * idx)); await objective("Call", 40)
	if idx == 1: await use("call the hoist")
	await objective("Hold", 15); tp(L().m("station") + Vector3(.8 * idx, 0, .5)); await w(8.0)
	# leave and come back into place: throw something
	await w(3.0)
	if idx == n - 1: ev("flare", true); await w(.1); ev("flare", false)
	await w(2.5); ok(get_tree().get_nodes_in_group("thrown").size() >= 1, "flare seen: %d" % get_tree().get_nodes_in_group("thrown").size()); await w(12.0); say("creatures alive here %d, clock %s" % [get_tree().get_nodes_in_group("creature").size(), str(L().hud.bar)])
	await objective("Extract", 70); ok(absf(L().hoist.n.position.y) < .02, "cage is down"); var gate: String = L()._lever_gate(); say("lever says: " + gate)
	tp(Vector3([.7, 0, -.7, 0][idx], 0, [.2, -.4, .3, .6][idx])); await w(1.5); ok(L()._lever_gate() == "", "all in: '%s'" % L()._lever_gate())
	if idx == n - 1: await use("close the gates")
	await till(func(): return L().over, 10, "gates shut")
	if idx == 0: await w(3.0); ok(G.main.menus.root.get_child_count() > 0, "host gets the choice"); G.main.menus.shut(); L().ev("_go_up")
	await till(func(): return G.progress.mission1 and G.main.menus.root.get_child_count() > 0, 25, "debrief"); ok(not get_tree().paused, "never paused"); await w(idx * 1.0); await click("RETURN"); await till(func(): return G.level is Hub and Net.mates.size() == n - 1 and Net.mates.values().all(func(m): return m.got and m.here and m.visible), 30, "back in the hub together, next mission %d" % (L().order + 1 if G.level is Hub else 0)); await w(3.0)

func skip_to(cp_: int, o: String) -> void: ## host restarts the squad at a checkpoint
	hist.clear(); await w(.5)
	if role == "host": Net.begin("mission1", cp_)
	await w(1.0); await till(func(): return G.level is Mission and L().cp == cp_ and Net.mates.values().all(func(m): return m.got), 40, "restarted at checkpoint %d" % cp_); await objective(o, 30)

func rough() -> void: # everything that can go wrong
	await skip_to(3, "Survey"); P().god = false; await w(1.0)
	var ds := [P().global_position]; for m in Net.mates.values(): ds.append(m.global_position)
	var mind := 9.0; for a in ds.size(): for b in a: mind = minf(mind, ds[a].distance_to(ds[b]))
	ok(mind > .3 and P()._fits(P().global_position + Vector3.UP * .03, 1.5), "spread out at a checkpoint: %.2f" % mind)
	# one after another everybody goes down
	await w(1.0 + idx * 2.0); P().hurt(999, P().global_position + Vector3.FORWARD, true); await w(.4); ok(P().down, "down")
	await till(func(): return L().over and G.main.menus.root.get_child_count() > 0, 25, "whole squad down: mission failed for all")
	await w(1.5); hist.clear(); if role == "host": G.main.menus.shut(); L().retry()
	await w(2.0); await till(func(): return G.level is Mission and not L().over and P().hp > 99 and Net.mates.values().all(func(m): return m.got and m.hp > 99), 40, "retry together at checkpoint %d" % L().cp); P().god = true
	# bleeding out, then back at the next checkpoint
	await objective("Survey", 30)
	if idx == 1: P().god = false; P().hurt(999, P().global_position + Vector3.FORWARD, true); P().bleed = 2.0; await till(func(): return P().gone and P().cam.top_level and P().cam.global_position.distance_to(Net.squad()[0].global_position) < 3.6 and (-P().cam.global_basis.z).dot((Net.squad()[0].global_position + Vector3.UP * 1.6 - P().cam.global_position).normalized()) > .8, 4, "bled out: watching a squadmate")
	else: await till(func(): return mate("BRAVO").flags & 256 != 0, 12, "BRAVO is out")
	await w(1.0); if role == "host": L().save_cp(4)
	if idx == 1: await till(func(): return not P().down and P().hp > 50, 8, "back in at the checkpoint, at %s" % P().global_position.snapped(Vector3.ONE * .1)); P().god = true
	else: await till(func(): return mate("BRAVO").hp > 50, 8, "BRAVO is back")
	# the recorder carrier leaves the game
	if role == "host": await w(.5); await skip_to(5, "Recorder")
	else: await skip_to(5, "Recorder")
	P().god = true
	if idx == n - 1: await w(1.0); await use("recorder"); await w(2.0); ok(P().carrying != null, "I have the recorder, and I am quitting"); say("DONE bad=%d" % bad); Net.leave(); await w(.5); get_tree().quit(); return
	await till(func(): return recs.has(2), 20, "someone has the recorder"); await till(func(): return Net.mates.size() == n - 2, 15, "CHARLIE left"); await till(func(): return L().rec_by == 0, 5, "the recorder dropped at %s" % L().tag("recorder").global_position.snapped(Vector3.ONE * .1)); ok(L().tag("recorder").global_position.y > -17, "and can be reached"); await w(1.0)
	if idx == 0: await use("recorder"); await till(func(): return P().carrying != null, 4, "host picked it up"); await w(2.0); say("host disappears"); say("DONE bad=%d" % bad); await w(.2); OS.kill(OS.get_process_id())
	else: await w(9.0); await till(func(): return G.main.where == "title" and not Net.on, 75, "host vanished: back at the menu"); ok(G.main.menus.root.get_child_count() > 0 and not get_tree().paused, "menu is up")

func click(t: String) -> void:
	await w(.3)
	for b in G.main.menus.root.find_children("*", "Button", true, false):
		if b.text.begins_with(t) and b.is_visible_in_tree():
			var r: Rect2 = b.get_global_rect(); ok(get_viewport().get_visible_rect().encloses(r), "button '%s' on screen" % b.text)
			for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = get_viewport().get_final_transform() * r.get_center(); e.global_position = e.position; Input.parse_input_event(e); await w(.06)
			await w(.2); return
	ok(false, "no button " + t)
func ui() -> void: # the menus with a real mouse and keyboard
	get_window().size = Vector2i(1280, 720); await w(.5)
	if role == "host":
		await click("PLAY"); await click("MULTIPLAYER"); await click("HOST"); await till(func(): return G.level is Hub and L().up, 20, "hosting puts me in the hub"); ok(L().hud.l_card.text.contains("JOIN"), "address on screen"); await till(func(): return Net.mates.size() == 1 and mate("BRAVO").got, 30, "friend walked in"); ok(L().hud.l_card.text == "" or not L().hud.l_card.text.contains("JOIN"), "address card gone"); await lockers()
		var e := InputEventAction.new(); e.action = "pause"; e.pressed = true; Input.parse_input_event(e); await w(.4); ok(G.main.menus.root.get_child_count() > 0 and P().ui and not get_tree().paused, "pause menu without stopping the world"); await click("RESUME"); await w(2.0); G.progress.accepted = true; Net.begin("mission2", 0); await till(func(): return G.level is Mission2, 30, "mission"); await w(24.0); L().ev("_hoist", [0.0, 9.0]); Net.begin("hub", 0); await till(func(): return G.level is Hub and Net.mates.size() >= 1, 30, "squad taken back to operations"); await w(8.0)
	elif idx == 1:
		await click("PLAY"); await click("MULTIPLAYER"); await till(func(): return Net.found.size() > 0, 8, "found the host by itself: %s" % str(Net.found.keys())); await w(.3); var le: LineEdit = G.main.menus.root.find_children("*", "LineEdit", true, false)[0]; le.grab_focus(); le.text = ""
		for ch in "127.0.0.1": var e := InputEventKey.new(); e.unicode = ch.unicode_at(0); e.keycode = ch.unicode_at(0) as Key; e.pressed = true; Input.parse_input_event(e); await w(.03)
		await click("JOIN"); await till(func(): return G.level is Hub and Net.mates.size() == 1, 20, "joining puts me in the host's hub"); ok(G.main.menus.root.get_child_count() == 0, "no menu in the way"); await lockers(); await till(func(): return G.level is Mission2, 40, "taken into the mission"); await till(func(): return G.level is Hub, 60, "and back to the hub"); await w(6.0)
	else:
		await w(22.0); Net.join(addr); var why := [""]; Net.failed.connect(func(x): why[0] = x); await till(func(): return why[0] != "", 14, "turned away"); ok(why[0].contains("underground"), "reason: " + why[0]); await till(func(): return Net.found.size() >= 0, 1, "-")

func jump(m: String, c: int, o: String) -> void:
	hist.clear(); await w(.5)
	if role == "host": Net.begin(m, c)
	await w(1.0); await till(func(): return is_instance_valid(L()) and L() is Deep and L().LV == m and L().cp == c and Net.mates.size() == n - 1 and Net.mates.values().all(func(q): return q.got), 60, "%s from checkpoint %d" % [m, c]); await objective(o, 40); P().god = true
func deep() -> void: # missions 2 and 3 with a squad
	await jump("mission2", 0, "tapping"); await w(1.0); tp(L().m("j1") + Vector3(.7 * idx, 0, 0)); await w(1.0); tp(L().m("sh1") + Vector3(.7 * idx, 0, 0)); await w(1.0); tp(L().m("sh1") + Vector3(-3.4 + .7 * idx, 0, 0)); await objective("Sluice gate 1", 15)
	if idx == 1: await use("gate 1")
	await till(func(): return L().opened[0], 15, "gate 1 open for everyone"); await till(func(): return L().depth_at(Vector3(-20, -1.5, 35.4)) > 1.3, 25, "the west gallery filled: %.2f" % L().depth_at(Vector3(-20, -1.5, 35.4))); await till(func(): return L().cp == 1, 20, "checkpoint 1")
	var cr := get_tree().get_nodes_in_group("creature").filter(func(c): return c.wd > .8); say("swimmers here %d, highest lift %.2f" % [cr.size(), cr.map(func(c): return c.lift).max() if cr.size() > 0 else 0.0])
	await jump("mission2", 2, "culvert"); tp(L().m("cist") + Vector3(0, 0, -.5 * idx)); await objective("Relay 7", 15); tp(L().m("teodoor") + Vector3(.5 * idx, 0, 0)); await objective("Radio room", 10); await objective("Teo", 15); await till(func(): return L().cp == 3, 15, "Teo found for everyone"); var T: Survivor = L().survivor; await w(3.0)
	if idx == n - 1: await use("stay here")
	await till(func(): return not T.following, 12, "a client told Teo to wait"); tp(L().m("d1") + Vector3(.7 * idx, 0, 0)); await w(2.0); ok(T.global_position.distance_to(P().global_position) > 5.0, "he waited: %.1f m, at %s" % [T.global_position.distance_to(P().global_position), T.global_position.snapped(Vector3.ONE * .1)])
	if idx == 1: await use("follow me"); await w(.3); tp(L().m("d1") + Vector3(.7, 0, 0))
	await till(func(): return T.following, 15, "following again"); await till(func(): return T.global_position.distance_to(L().m("d1")) < 5.0, 25, "he came: at %s" % T.global_position.snapped(Vector3.ONE * .1)); await w(1.0)
	if role == "host": T.hurt(400, Vector3.ZERO)
	await till(func(): return T.down and T.hp <= 0, 5, "Teo down on every machine"); await w(.5); ok(T.help.enabled, "can be helped")
	if idx == n - 1: await use("get teo")
	await till(func(): return not T.down and T.hp > 30, 20, "Teo back up everywhere"); if role == "host": T.god = true
	await w(.5); if idx == 1: await use("gate 3")
	await till(func(): return L().opened[2] and L().cp == 4, 40, "gate 3, checkpoint 4"); await till(func(): return get_tree().get_nodes_in_group("creature").any(func(c): return c.kind == 2), 10, "the matriarch is here on this machine")
	await jump("mission2", 5, "Back to the hoist"); if role == "host": L().survivor.god = true
	tp(L().m("station") + Vector3(.7 * idx, 0, 2)); await till(func(): return L().survivor.global_position.distance_to(L().m("station")) < 9, 30, "Teo at the station"); await objective("Call", 5)
	if idx == 1: await use("call the hoist")
	await objective("Extract", 90); tp(Vector3([.7, 0, -.4, .4][idx], .05, [.2, .9, .5, .9][idx])); await till(func(): return L()._lever_gate() == "", 15, "everybody and Teo in the cage"); await w(.5)
	if role == "host": aim(L().hoist.lever.global_position); await w(.2); ev("use", true); await w(.3); ev("use", false)
	await till(func(): return L().over, 10, "gates shut")
	if role == "host": await w(5.0); ok(G.main.menus.root.get_child_count() > 0, "host gets the choice"); G.main.menus.shut(); L().ev("_go_down_deep")
	hist.clear(); await till(func(): return is_instance_valid(L()) and L() is Mission3 and Net.mates.size() == n - 1 and Net.mates.values().all(func(q): return q.got), 60, "straight on into mission 3 together"); P().god = true; await objective("Ground control", 50); await w(1.0)
	var j: String = ["jack1", "jack2", "jack3"][mini(idx, 2)]; tp(L().m("store")); await w(1.0 + idx * 1.5)
	await grab(j); ok(P().carrying != null, "carrying %s" % j); await till(func(): return L().who.values().filter(func(x): return x > 0).size() == mini(n, 3), 15, "one jack each: %s" % str(L().who)); await w(1.5)
	for m in Net.mates.values(): var k: String = N_of(m.id); ok(k != "" and L().tag(k).global_position.distance_to(m.global_position) < 2.0, "%s is seen carrying %s" % [m.card.name, k])
	if idx < 3: await brace(idx)
	await till(func(): return L().braced() == 3, 60, "three braced on every machine: %s" % str(L().strokes)); await objective("Interlock", 25)
	if idx == n - 1: await use("turn the wheel")
	await till(func(): return L().blast.open, 25, "bulkhead open"); tp(L().m("cav") + Vector3(.8 * idx, 0, 0)); await till(func(): return L().cp == 4, 20, "at the drill face")
	if idx == 1: tp(L().m("mag")); await w(.3); await use("take the detonators")
	await till(func(): return L().caps, 20, "detonators for everyone"); tp(L().m("edge") + Vector3(-.8 * idx, 0, -.5)); await objective("Decide", 30)
	if idx == n - 1: await use("blow the breach")
	await till(func(): return L().breach == "sealed", 20, "sealed on every machine"); await w(2.0); ok(L().cd_t > 20, "clock %.0f" % L().cd_t); tp(L().m("ventin") + Vector3(.6 * idx, 0, .8)); await w(1.0)
	if idx == 0: await use("force the vent")
	await w(3.5); tp(L().m("ventout") + Vector3(.7 * idx, 0, 0)); await till(func(): return L().cp == 6, 20, "all out"); await objective("Back to the hoist", 10); ok(not P().down, "nobody under the rock"); tp(L().m("station") + Vector3(.7 * idx, 0, 1)); await w(1.0); hist.clear()
	if idx == 1: await use("call the hoist")
	await objective("Extract", 110); tp(Vector3([.7, 0, -.7, .4][idx], .05, [.2, .9, .6, .9][idx])); await till(func(): return L()._lever_gate() == "", 10, "all in the cage")
	if role == "host": aim(L().hoist.lever.global_position); await w(.2); ev("use", true); await w(.3); ev("use", false)
	await till(func(): return G.progress.mission3 and G.main.menus.root.get_child_count() > 0, 30, "debrief, breach %s" % G.progress.breach)
func aim(p: Vector3) -> void: var d := p - P().cam.global_position; P().rotation.y = atan2(-d.x, -d.z); P().head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
func N_of(id: int) -> String:
	for k in L().who:
		if L().who[k] == id: return k
	return ""
func at_it(i: Interact) -> bool:
	for r in [1.0, 1.4, .8, 1.9]:
		for a in 16:
			var f := P()._floor_at(i.global_position + Vector3(cos(a * TAU / 16) * r, 0, sin(a * TAU / 16) * r), .5, 3.0)
			if f.is_empty() or not P()._fits(f.position + Vector3.UP * .03, 1.6): continue
			tp(f.position); await w(.12); aim(i.global_position); await w(.12)
			if P().focus == i and i.why_not() == "": return true
	return false
func grab(j: String) -> void: if await at_it(L().pick[j]): ev("use", true); await w(1.3); ev("use", false); await w(1.0)
func brace(i: int) -> void:
	for z in 4:
		if not await at_it(L().base_i[i]): ok(false, "no place to work at support %d" % i); return
		ev("use", true); await w(float(L().base_i[i].hold) + .4); ev("use", false); await w(1.3)

func dot(i: int) -> void: ## pick the mission on the shaft drawing
	var mp: ShaftMap = G.main.menus.root.find_children("*", "ShaftMap", true, false)[0]; var pt: Vector2 = get_viewport().get_final_transform() * (mp.global_position + mp.dot(i))
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = pt; e.global_position = pt; Input.parse_input_event(e); await w(.1)
	await w(.2)
func fetch_(key: String) -> void:
	var i: Interact = L().finds[key][0]; var p := i.global_position
	for a in 16:
		var c := p + Vector3(cos(a * TAU / 16), 0, sin(a * TAU / 16)) * 1.1; var f := P()._floor_at(c, .5, 2.0)
		if f.is_empty() or not P()._fits(f.position + Vector3.UP * .03, 1.6): continue
		tp(f.position); await w(.12); var d := p - P().cam.global_position; P().rotation.y = atan2(-d.x, -d.z); P().head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length()); await w(.12)
		if P().focus != i: continue
		say(P().hud.l_prompt.text); ev("use", true); await w(i.hold + .45); ev("use", false); await w(.3); return
	ok(false, "cannot reach " + key)
func sig() -> String: ## the finds as a fingerprint
	var o := []; for k in L().finds: var q = L().finds[k]; o.append("%s%s%s%s" % [k, q[2], q[3], q[1].global_position.snapped(Vector3.ONE * .1)])
	o.sort(); return str(hash(str(o)))
func bags() -> Array: return L().finds.keys().filter(func(k): return L().finds[k][2] == "bag")
func haul() -> void: ## salvage in a squad
	G.progress.up = {"health": 0, "regen": 0, "carry": 0, "revive": 1 if idx == 1 else 0, "loot": 0}; G.progress.stash = []; await w(9.0); if Net.host: for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	say("FINDS %d %s" % [L().finds.size(), sig()]); var at: Vector3 = L().m("station") + Vector3(0, .05, 3); tp(at + Vector3(idx - 1.0, 0, 0)); await w(4.0); var n0: int = L().finds.size(); ok(n0 == 13, "13 finds")
	if idx == 1: await fetch_("sal_0_0"); ok(P().pack.size() == 1, "I have it: %s" % str(P().pack))
	await till(func(): return not L().finds.has("sal_0_0"), 15, "gone for everyone"); if idx != 1: ok(P().pack.is_empty(), "and not in my pack")
	tp(at + Vector3((idx - 1.0) * 1.6, 0, 0)); await w(1.0)
	if idx == 1: await w(1.0); ev("drop", true); await w(.1); ev("drop", false); await w(.4); ok(P().pack.is_empty(), "put it down for a friend")
	await till(func(): return L().finds.keys().any(func(k): return k.begins_with("drop_")), 10, "lying there for everyone"); await w(1.5)
	var dk = L().finds.keys().filter(func(k): return k.begins_with("drop_"))
	if idx == 0 and dk.size(): await fetch_(dk[0]); ok(P().pack.size() == 1, "taken over from BRAVO: %s" % str(P().pack))
	await till(func(): return L().finds.size() == n0 - 1, 15, "gone again"); await w(1.0); tp(at + Vector3((idx - 1.0) * 1.6, 0, 0)); await w(1.0)
	# everybody is down; BRAVO has the injector
	if idx == 0: P().pack = [["fossil", 600], ["tape", 90]]
	if idx == 1: P().pack = [["jar", 210]]
	await w(1.0); P().god = false; P().hurt(500, P().global_position, true); await w(1.5); ok(P().down and not L().over, "all down, not over: somebody can still get up")
	if idx == 1: ev("use", true); await w(2.8); ev("use", false); ok(P().hp > 0, "second wind"); P().god = true
	else: await till(func(): return mate("BRAVO").hp > 0, 8, "BRAVO got up alone")
	# ALPHA bleeds out: the pack stays, BRAVO fetches it
	if idx == 0: P().bleed = .3; await w(.8); ok(P().gone and P().pack.is_empty(), "out, pack left behind")
	await till(func(): return bags().size() == 1, 10, "ALPHA's pack lies there %s" % str(L().hud.pins.values().map(func(q): return q[1]))); await w(.5)
	if idx == 1: await fetch_(bags()[0]); ok(Salvage.worth(P().pack) == 900, "carrying both: %s" % str(P().pack))
	await till(func(): return bags().is_empty(), 12, "pack taken"); await w(1.0)
	# now BRAVO falls too, nobody left
	if idx == 1: P().god = false; P().hurt(500, P().global_position, true)
	await till(func(): return L().over, 12, "squad wiped"); await w(4.0); ok(Salvage.loose.values().filter(func(q): return q[0] == "bag").size() == 1, "BRAVO's pack remembered by all")
	if idx == 0: await click("TRY AGAIN")
	await till(func(): return is_instance_valid(G.level) and L() is Mission and not L().over and Net.mates.size() == n - 1 and Net.mates.values().all(func(m): return m.got), 40, "down again together"); await w(2.0); ok(bags().size() == 1, "the pack is where BRAVO fell"); say("FINDS %d %s" % [L().finds.size(), sig()])
	G.main.show_debrief("TEST", "x", P().stats); await w(.5)

func vaultp() -> void: ## one starts the drill, another clears the jam, everybody sees the same door open on the same things
	await w(9.0); if Net.host: for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	var v: Vault = L().vault; P().god = true; var spot_: Vector3 = L().m("vltout") + Vector3((idx - 1.0) * .8, .05, .1); tp(spot_); await w(2.0); aim(v.use.global_position); await w(1.0)
	if idx == 1: ev("use", true); await w(1.3); ev("use", false)
	await till(func(): return v.on, 12, "drill running for me"); Engine.time_scale = 1.0
	await till(func(): return v.jammed, 45, "jam seen at %.2f" % v.p); await w(.5 + idx)
	if idx == n - 1: aim(v.use.global_position); await w(.3); ev("use", true); await w(3.2); ev("use", false)
	await till(func(): return v.on, 20, "cleared by the last of us")
	if Net.host: v.p = .97; v.jams = 2; v._tell(true, false)
	await till(func(): return v.open, 15, "open"); await w(4.5); ok(L().finds.keys().filter(func(k): return k.begins_with("vlt_")).size() == 4, "same four things %s" % str(L().finds.keys().filter(func(k): return k.begins_with("vlt_")).map(func(k): return L().finds[k][3])))
	if idx == 1: await fetch_("vlt_0"); ok(P().pack.size() == 1, "case is mine")
	await till(func(): return not L().finds.has("vlt_0"), 15, "case gone for everyone")

func quiet_() -> void: ## Mission 4 in a squad: one runs the fans, another copies, everybody is told; then out and home
	await jump("mission4", 1, "research files"); await w(3.0); P().god = true; ok(get_tree().get_nodes_in_group("creature").size() > 40 if role == "host" else L().hud != null, "sleepers in: %d" % get_tree().get_nodes_in_group("creature").size())
	if idx == 1: tp(L().m("plantsw") + Vector3(0, -1.1, 1.0)); await w(1.5); aim(L().cov_i[0].global_position); await w(.4); ev("use", true); await w(1.3); ev("use", false)
	await till(func(): return L().on[0] > 0.0, 15, "fans on for me, bar %s" % str(L().hud.bar.keys())); await w(3.0)
	if idx == n - 1: tp(L().m("t1")); await w(1.5); aim(L().term_i[0].global_position); await w(.4); ev("use", true); await w(1.7); ev("use", false)
	await till(func(): return L().copy[0] > 0.0, 15, "copying for me"); await till(func(): return L().files[0], 40, "file one for everyone"); await w(3.0); ok(L().cp == 2 or role != "host", "checkpoint %d" % L().cp)
	await jump("mission4", 5, "end of the station"); await w(1.0); tp(L().m("edge") + Vector3(idx * .8 - 1.0, 0, 0)); await objective("survey cage", 40)
	if idx == 1: tp(L().tag("bell").global_position + Vector3(0, -1.15, 1.1)); await w(1.0); aim(L().bell_i.global_position); await w(.4); ev("use", true); await w(1.8); ev("use", false)
	await till(func(): return L().hoist == L().second and L().hoist.n.position.y < .1, 50, "cage down for me"); await w(3.0); tp(L().second.n.global_position + Vector3(idx * .7 - .7, .1, .1)); await w(2.5)
	if idx == n - 1: aim(L().hoist.lever.global_position); await w(.4); ev("use", true); await w(.4); ev("use", false)
	await till(func(): return G.progress.mission4 and G.main.menus.root.get_child_count() > 0, 40, "debrief")
