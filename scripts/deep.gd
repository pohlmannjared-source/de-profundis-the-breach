class_name Deep
extends Mission
## What Missions 2 and 3 share: riding in, carrying kit over from the level above, standing a siege at the hoist.

static var carry := {}    ## kit brought straight down from the previous mission
var LV := ""
var survivor: Survivor = null
var cd_name := "HOIST ARRIVING"
var queen_t := 6.0

func m0(n: String) -> Vector3: return peek(LV, n)
func events() -> Array: return super() + ["_card", "_kit_note", "_board", "_seen_off"]
func requests() -> Array: return super() + ["_ask_board"]
var boards := {}          ## tag -> Boards
func _board(t: String, n: int) -> void: if boards.has(t): boards[t].put(n)
func _ask_board(t: String, d: float) -> void: if boards.has(t): boards[t].strike(clampf(d, 0.0, 3.0))

## Host: one of the infected. o: look, armed, feign, lost, work, beat (marks), lines, face, roam
func staff(p: Vector3, o := {}) -> Infected:
	var c: Infected = Creature.make(Creature.INFECTED); c.look = o.get("look", -1); c.armed = o.get("armed", false); c.feign = o.get("feign", false); c.lost = o.get("lost", false); c.lines = o.get("lines", []); c.roam = o.get("roam", 3.5); c.position = p + Vector3.UP * .06; c.rotation.y = o.get("face", randf() * TAU); c.st = Creature.WANDER
	for k in o.get("beat", []): c.beat.append(m(k))
	add_child(c); if o.get("work", false): c.beat = [p]; c.pause = 1e9; c.ir.mode = "work"
	return c
func on_shot(_p: Vector3) -> void: pass
func on_fire(_p: Vector3) -> void: pass
func lost_mate(_id: int) -> void: pass
func _process(_dt: float) -> void: pass
func _card(t: String) -> void: hud.card(t); await wait(13.0); if is_instance_valid(hud) and hud.l_card.text == t: hud.card("")
func card(h: String, t: String) -> void: ev("_card", ["[b][font_size=30]%s[/font_size][/b]\n%s" % [h, t]])

## Builds the level and puts everyone in it. `at` and `to`: start mark and where to look, per checkpoint.
func _begin(lv: String, c: int, at: String, to: Vector3) -> void:
	LV = lv; cp = c; dark = true; gas_live = false; var p := m0(at) + Vector3.UP * .05; setup(lv, p, 0.0); if Net.on: _spread(p)
	player.face(to); var k: Dictionary = kept if c > 0 and kept.get("level", "") == lv else carry if c == 0 and carry.get("level", "") == lv else {}
	if k.has("inv"):
		player.inv = k.inv.duplicate(); player.battery = maxf(k.battery, 45); player.mask_air = maxf(k.mask, 40); player.stats = k.stats.duplicate(); if player.inv.medkit < 1: player.inv.medkit = 1
		if k.has("pack"): player.pack = k.pack; carry.erase("pack"); player.heft() # once: after that it is in your hands
		if k.get("side", player.side) != player.side: player.take_side(k.side)
		for w in k.ammo: if player.ammo.has(w): player.ammo[w] = k.ammo[w]
	var nav := NavigationRegion3D.new(); nav.navigation_mesh = load("res://assets/levels/%s_nav.res" % lv); add_child(nav)
	player.used.connect(func(w): used[w] = used.get(w, 0) + 1); Snd.bed("amb", "amb_deep", -8); hoist = Hoist.wrap(tag("cage_m"))
	if c == 0: _ride_set()
	else: hoist.n.position.y = 34.0; hoist.goal = 34.0
	var cb := tag("callbox").global_position; var ci := Interact.make(self, cb + Vector3(-.3, 0, 0), Vector3(.7, 1.1, .8), "Call the hoist", _call, 1.4, true).share("call"); lever_tick(ci, tag("callbox")); ci.gate = _call_gate
	L.set_lamp(tag("wl_station"), true)
	AutoDoor.fit(self)

func _call_gate() -> String: return ""

func _supplies(ammo_: Array, med: Array, bat: Array) -> void:
	for k in ammo_: item(m(k), "ammobox", _ammo(), G.dif().ammo, "Take ammunition")
	for k in med: item(m(k), "medkit", "medkit", 1, "Take trauma kit")
	for k in bat: item(m(k), "battery", "battery", 1, "Take battery")

## Host: the cage comes down, the gates open, and it leaves again once everybody is out.
func _ride_down(lines: Array, arrived_line: String) -> void:
	await wait(1.0); ev("_hoist", [0.0, 3.1]); for l in lines: say(l[0], l[1])
	await hoist.arrived; ev("_gate", [true]); await wait(.8); say("Mercer", arrived_line); _cage_up()

func _cage_up() -> void:
	await until(func(): return Net.squad().size() > 0 and Net.squad().all(func(q): return q.global_position.distance_to(m("hoist")) > 3.2 and q.global_position.y < 3)); await wait(2.0); ev("_ridef", [false]); ev("_gate", [false]); await wait(1.4); ev("_hoist", [34.0, 4.0]); await until(func(): return hoist.n.position.y > 20 and anyone(func(q): return q.global_position.z > 9)); ev("_segs_gone")

func _rouse(from: Array, to: Vector3, runts := 3) -> void: ## host: something heard that. Adults and packs by turns
	for i in from.size():
		_hunt(_pack(from[i], runts) if i % 2 == 0 else [_wander(m(from[i]))], to); Snd.at("cr_scream" + str(randi() % 2), m(from[i]), 0, randf_range(.85, 1.1), 90, 10); await wait(2.6)

## Host: hold the station until the cage is down.
func _stand(T: float, from: Array, total: int, queen: String, line: String) -> void:
	unmark(); Snd.at("lever", tag("callbox").global_position); say("Mercer", line); objective("Hold", "Survive until the hoist arrives."); G.make_noise(m("station"), 80.0, self); var n := Net.size; T += 7.0 * (n - 1); total += 3 * (n - 1) + int(6 * G.dif().more); ev("_bell", [T]); var t := 0.0; var wave := []; var cap := 3.0 + n + 2.0 * float(G.dif().more); var q0 := false
	for i in total: wave.append([2.0 + (T - 9.0) * i / float(maxi(1, total - 1)), from[i % from.size()]])
	while t < T and not over:
		await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt
		if wave.size() and t > wave[0][0]:
			var w: Array = wave.pop_front(); var sq := Net.squad(); var load_ := 0.0
			for q in get_tree().get_nodes_in_group("creature"): if near(q.global_position, 38): load_ += .4 if q.kind == Creature.RUNT else 1.0
			if sq.size() > 0 and load_ < cap: var cs: Array = _pack(w[1], 3) if (total - wave.size()) % 3 == 0 else [_wander(m(w[1]))]; _hunt(cs, sq.pick_random().global_position); Snd.at("cr_scream" + str(randi() % 2), cs[0].global_position, 0, randf_range(.85, 1.1), 90, 10)
		if queen != "" and not q0 and t > T - queen_t: q0 = true; var q := Creature.spawn(m(queen) + Vector3.UP * .1, Creature.HUNT, 0, Creature.MATRIARCH); q.target = m("station"); Snd.at("cr_scream1", q.global_position, 3, .8, 90, 14)
		if int(t) % 6 == 0 and int(t - dt) % 6 != 0: G.make_noise(m("station"), 60.0, self)
	if over: return
	ev("_landed"); say("Mercer", "Cage is down! Get in, get in!"); mark(m("hoist") + Vector3.UP * 1.3, "HOIST")

func _lever_gate() -> String:
	var x := _aboard(); if x != "": return x
	var sq := Net.squad(); var inn := sq.filter(func(q): return hoist.inside(q.global_position)).size()
	if inn < sq.size() and sq.size() == 1: return "Get inside the cage first"
	return "" if inn >= sq.size() else "Waiting for the squad: %d of %d in the cage" % [inn, sq.size()]
func _aboard() -> String: return ""

func _end_up(head: String, body: String) -> void: ## everybody rides back to the surface
	hoist.ride = true; player.riding = true; hoist.travel(40, 3.0); await wait(5.0); hud.fade_out(2.0); await wait(2.3); _record(); G.main.show_debrief(head, body, player.stats)
func _record() -> void: G.progress[LV] = true; G.progress.sel = G.next(); G.progress.runs += 1; G.progress.deepest = maxi(int(G.progress.deepest), G.depth(LV)); G.save()

func _physics_process(dt: float) -> void:
	if player == null: return
	if cd_t > 0.0: cd_t = maxf(0, cd_t - dt); hud.bar["h"] = ["%s   %d:%02d" % [cd_name, int(ceil(cd_t)) / 60, int(ceil(cd_t)) % 60], 1.0 - cd_t / cd_len]
	else: hud.bar.erase("h")
	lvl_t += dt; if int(lvl_t / 6.0) != int((lvl_t - dt) / 6.0) and randf() < .7: Snd.here("drip" + str(randi() % 3), player.global_position + Vector3(randf_range(-6, 6), 2, randf_range(-6, 6)), -8)
	_tick(dt)
func _tick(_dt: float) -> void: pass
