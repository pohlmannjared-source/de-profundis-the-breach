extends Node
# dev-only: plays each level by driving the same interactions a player would use
var t0 := 0.0
func log_(s: String) -> void: print("[bot %.1f] %s" % [Time.get_ticks_msec() * .001, s])
func P() -> Player: return G.player
func ints() -> Array: return G.level.find_children("*", "Interact", true, false) if G.level else []
func free_at(p: Vector3) -> bool:
	var s := CapsuleShape3D.new(); s.radius = .29; s.height = 1.6; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 1 | 32; q.transform.origin = p + Vector3.UP * 1.0; return P().get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
## Stands next to it, looks at it and holds the real F key.
func use(txt: String) -> bool:
	for i in ints():
		if not (i.enabled and i.prompt.to_lower().contains(txt.to_lower())): continue
		var why: String = i.why_not()
		if why != "": log_("blocked: %s -> %s" % [txt, why]); return false
		var fired := [false]; var act_: Callable = i.action; i.action = func(): fired[0] = true; i.action = act_; act_.call()
		for r in [1.1, .8, 1.5, 1.9]:
			for a in 16:
				var c: Vector3 = i.global_position + Vector3(cos(a * TAU / 16) * r, 0, sin(a * TAU / 16) * r); var h: Dictionary = P().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * 3.0, 1))
				if h.is_empty() or not free_at(h.position + Vector3.UP * .03): continue
				P().global_position = h.position + Vector3.UP * .03; P().velocity = Vector3.ZERO; await get_tree().physics_frame; await get_tree().physics_frame; aim_at(i.global_position); await get_tree().physics_frame; await get_tree().physics_frame; await get_tree().process_frame
				if P().focus != i: continue
				ev("use", true); var t := 0.0
				while not fired[0] and t < i.hold + 1.0: await get_tree().process_frame; t += get_process_delta_time()
				ev("use", false); await w(.05); log_("%s F for %.1fs: %s" % ["used with" if fired[0] else "FAILED holding", t, txt]); return fired[0]
		log_("MISSING spot to use: " + txt); return false
	log_("MISSING: " + txt); return false
func tp(p: Vector3) -> void: P().global_position = p + Vector3.UP * .1; P().velocity = Vector3.ZERO
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func ev(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func press(a: String, t := .1) -> void: ev(a, true); await w(t); ev(a, false); await w(.03)
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("diff="): G.progress.diff = int(x.substr(5))
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.0); var where: String = G.main.where; log_("start " + where); get_tree().create_timer(900).timeout.connect(func(): log_("TIMEOUT obj=" + G.level.hud.l_obj.text); get_tree().quit())
	if "charge" in OS.get_cmdline_user_args():
		P().god = true; await waitobj("RESTORE", 60); tp(G.level.m("station")); await w(9); tp(Vector3(0, 0, 21)); await w(2); tp(G.level.m("j1")); await w(2); tp(G.level.m("door_out")); await use("wheel"); await use("charge"); await waitobj("SURVEY", 15); await use("generator"); await w(3); log_("power %s cp %d" % [G.level.power, G.level.cp]); get_tree().quit(); return
	if "cpcheck" in OS.get_cmdline_user_args(): await w(4); log_("cp ok obj=%s pos=%s hp=%.0f" % [obj(), P().global_position.snapped(Vector3.ONE * .1), P().hp]); get_tree().quit(); return
	if "death" in OS.get_cmdline_user_args(): P().hurt(500, Vector3.ZERO, true); await w(4); log_("dead menu %s" % (G.main.menus.root.get_child_count() > 0)); G.main.menus.shut(); G.level.retry(); await w(3); log_("retry ok hp=%.0f obj=%s" % [P().hp, obj()]); get_tree().quit(); return
	if "walk0" in OS.get_cmdline_user_args(): await waitobj("RESTORE", 60); await walktest(0, PI, 6.0); get_tree().quit(); return
	if "walk" in OS.get_cmdline_user_args():
		G.level.hoist.n.position.y = 0.0; G.level.hoist.goal = 0.0; G.level.hoist.gate(true); tp(Vector3(0, 0, -.2)); await walktest(0, PI, 5.0); tp(Vector3(-4.0, 0, 32.4)); await walktest(0, PI / 2, 9.0); get_tree().quit(); return
	for x in OS.get_cmdline_user_args(): if x.begins_with("trace="): var q := x.substr(6).split(","); await trace_test(q[0], q[1]); get_tree().quit(); return
	await call(where); log_("END OK"); get_tree().quit()
func obj() -> String: return G.level.hud.l_obj.get_parsed_text().split("\n")[0]
func waitobj(s: String, mx := 30.0) -> void:
	var t := 0.0
	while not obj().contains(s.to_upper()) and t < mx: await w(.1); t += .1
	log_(("objective: " if t < mx else "STUCK waiting for " + s + ", at: ") + obj())
func title() -> void: await w(2)
func hub() -> void:
	G.progress.tutorial = true; G.progress.accepted = false; await use("vance"); await w(.3); await use("briefing"); await w(.3); log_("paused %s" % get_tree().paused); G.main.menus.shut(); G.progress.accepted = true; G.level._orders(0); await use("customise"); await w(.5); var u = G.main.find_children("*", "LoadoutUI", true, false); 
	for t in ["primary", "pistol", "gear", "protect"]: u[0].tab = t; u[0]._all(); await w(.1)
	for p in ["shotgun", "shield", "carbine"]: G.loadout.primary = p; u[0].tab = "primary"; u[0]._all(); await w(.1); log_("%s %.1f kg" % [p, G.weight()])
	u[0]._close(); await w(.3); log_("paused %s uis %d" % [get_tree().paused, G.main.find_children("*", "LoadoutUI", true, false).size()]); await use("deploy"); await w(3.5); log_("cage %.1f p %.1f" % [G.level.hoist.n.position.y, P().global_position.y]); await w(7); log_("now " + G.main.where)
func tutorial() -> void:
	var L = G.level; L.auto_skip = true; await w(2); tp(L.m("m1")); await w(.6); tp(Vector3(0, 0, 13)); await w(.5); P().lean = 1.0; Input.action_press("lean_r"); await w(.6); Input.action_release("lean_r"); tp(L.m("m3")); await waitobj("2:")
	tp(Vector3(2.3, 0, 21)); await w(1.6); log_("step=%s trip=%d pos=%s" % [L.step, L.trip, P().global_position]); tp(Vector3(2.3, 0, 30.4)); await w(1.5); log_("step=%s pos=%s" % [L.step, P().global_position]); G.make_noise(L.m("s3"), 26, _fake(L)); await w(1.0)
	if not L.d[3].locked: tp(L.m("dark") + Vector3(0, 0, .5)); await w(3); await use("restore power"); P().battery = 0.0; await w(.3); log_("battery floor %.0f" % P().battery); await press("torch"); await w(.3); await use("restore power"); await w(.5); await press("nvg"); log_("torch %s nvg %s bat %.0f used %s frozen %s" % [P().torch_on, P().nvg_on, P().battery, L.used, P().frozen]); await w(.8); await use("restore power"); await use("take battery"); await w(.3); await use("restore power"); await press("battery"); await w(.8); await use("restore power"); await w(.5); tp(Vector3(0, 0, 45.6)); await waitobj("4:")
	await w(.3); await use("take the carbine"); await w(.5); tp(L.m("range")); await w(.4)
	await shoot(L, ["t0", "t1", "t2"]); await press("reload"); await w(3.2); await press("w2"); await w(.8); await shoot(L, ["t0", "t1"]); await w(.8); tp(L.m("shieldspot")); P().look(Vector2(PI / .0021 * .0021, 0) * 0); P().rotation.y = PI; Input.action_press("aim"); await w(9); Input.action_release("aim"); log_("blocks %s shield %s hp %.0f" % [L.used.get("block"), P().shield_hp, P().hp]); await press("melee"); await waitobj("5:"); await w(.6); tp(L.m("stage")); await w(.4); tp(Vector3(-7.4, 0, 46.2)); P().face(Vector3(-12, 0, 46.2)); await w(.3); log_("hint: " + P().hud.l_prompt.text); await press("jump"); await w(1.6); log_("climbed to %s obj=%s" % [P().global_position.snapped(Vector3.ONE * .01), obj()])
	await w(.3); await use("wheel"); await use("breaching"); await use("snake"); await w(1.5); await use("breaching charge"); tp(Vector3(-7.0, 0, 46.2)); await w(6.5); log_("door open %s hp %.0f" % [L.blast.open, P().hp]); tp(L.m("door_in") + Vector3(0, 0, 1.0)); await shoot(L, ["h0", "h1", "h2"]); tp(L.m("rap_top")); await waitobj("6:"); await w(.4); await use("clip onto"); await w(.3); log_("weapon " + P().wid()); Input.action_press("back"); await w(7.5); Input.action_release("back"); log_("y %.1f rope %s" % [P().global_position.y, P().rope.is_empty()]); await waitobj("7:"); await use("rebreather"); await w(.3); await press("mask"); await w(.4); tp(L.m("gasc")); await w(1); log_("lowO2 %s o2 %.0f" % [P().in_low_o2, P().o2]); tp(L.m("gasc") + Vector3(0, 0, 8)); await w(.5); await press("medkit"); await waitobj("8:", 8); tp(L.m("obs")); await w(26); log_("still %.1f" % P().still_t); await until_card("NOISE", 30); await press("jump"); await w(8); await waitobj("COMPLETE"); await use("leave"); await w(3); log_("now %s tut=%s" % [G.main.where, G.progress.tutorial])
func _fake(L) -> Throwable: var t := Throwable.new(); t.kind = "noisemaker"; L.add_child(t); t.global_position = L.m("s3") + Vector3.UP * .5; return t
func until_card(s: String, mx: float) -> void:
	var t := 0.0
	while not G.level.hud.l_card.text.contains(s) and t < mx: await w(.1); t += .1
	log_("card %s after %.1f" % [s, t])
func aim_at(p: Vector3) -> void: var d := p - P().cam.global_position; P().rotation.y = atan2(-d.x, -d.z); P().head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
func shoot(L, names: Array) -> void:
	for n in names:
		var tg = L.tag(n).find_children("*", "Target", true, false)[0]; var tries := 0
		if n[0] == "h": tp(L.tag(n).global_position + (Vector3(0, 0, -1.6)))
		while tg.up and tries < 25:
			aim_at(tg.body.global_position)
			if P().ammo[P().wid()] == 0: P().ammo[P().wid()] = 9
			P().ads = 1.0; ev("fire", true); await w(.06); ev("fire", false); await w(.16); tries += 1
		log_("target %s down=%s shots=%d" % [n, not tg.up, tries])
func alive() -> int: return get_tree().get_nodes_in_group("creature").size()
func mission1() -> void:
	var L = G.level; L.auto_skip = true; P().god = true; await waitobj("RESTORE", 60); log_("cage y %.2f player y %.2f" % [L.hoist.n.position.y, P().global_position.y]); await w(2); Input.action_press("fwd"); P().rotation.y = PI; await w(2.5); Input.action_release("fwd"); log_("walked to %s" % P().global_position); tp(L.m("station")); await w(12); log_("cage y %.1f" % L.hoist.n.position.y); tp(Vector3(0, 0, 21)); await w(3); log_("creatures %d" % alive()); tp(L.m("j1")); await w(2)
	tp(L.m("gen") + Vector3(2, 0, 0)); await waitobj("FIND A FUSE", 8); tp(L.m("quarters")); await w(1); log_("west has %d creatures" % alive()); tp(L.m("pump")); await w(.5); await use("take the fuse"); await waitobj("RESTORE", 5); log_("cp %d" % L.cp)
	await use("generator"); await waitobj("BULKHEAD"); tp(L.m("gen")); await w(8); var c = get_tree().get_nodes_in_group("creature"); for x in c: log_("cr st=%d d=%.1f pos=%s" % [x.st, x.global_position.distance_to(P().global_position), x.global_position])
	log_("dmg taken would be: %.0f" % P().stats.dmg); tp(L.m("door_out")); await w(.5); await use("snake"); await w(1.2); await use("turn the wheel"); await waitobj("SURVEY", 8); tp(L.m("camp")); await w(1); tp(L.m("log2") + Vector3(.8, 0, .8)); await waitobj("KILO'S ROPE", 12); tp(L.m("sort")); await w(1); await use("release the winch"); await waitobj("DRILL", 8); log_("winch woke %d" % alive()); await w(5); tp(L.m("rap_top")); await w(.3); await use("clip onto kilo"); Input.action_press("back"); await w(4); for x in get_tree().get_nodes_in_group("creature"): if x.st == 8: log_("climber y %.1f player y %.1f" % [x.global_position.y, P().global_position.y])
	await w(6.5); Input.action_release("back"); await waitobj("RECORDER", 6); log_("y %.1f" % P().global_position.y); tp(L.m("cradle") + Vector3(-1, 0, 0)); await waitobj("THE NEST", 8); log_("below %d creatures, mother %s asleep %s" % [alive(), is_instance_valid(L.mother), L.mother.st == Creature.DORMANT]); tp(L.m("rec") + Vector3(0, 0, -1.2)); await w(.3); await use("pick up the recorder"); await waitobj("GET OUT"); await w(3); tp(L.m("rap_bot") + Vector3(.5, 0, 0)); await w(.2); await use("clip on and climb"); Input.action_press("fwd"); await w(15); Input.action_release("fwd"); log_("top y %.1f" % P().global_position.y); await w(.5); tp(L.m("camp")); await waitobj("ANOTHER"); log_("byp %d" % L.byp.size()); P().mask_on = true; tp(L.m("crawl")); await w(1); log_("lowo2 %s o2 %.0f crouch %s" % [P().in_low_o2, P().o2, P()._blocked_above()]); tp(L.m("gas")); await w(.4); log_("gas %s" % P().in_gas); tp(L.m("exit")); await waitobj("CALL"); await use("call the hoist"); tp(L.m("station")); await w(20); log_("creatures %d hud %s" % [alive(), L.hud.bar]); await waitobj("EXTRACT", 40); log_("cage %.2f" % L.hoist.n.position.y); tp(L.m("hoist")); await w(.5); P().face(L.hoist.lever.global_position); P().global_position = Vector3(.7, .05, .2); await w(.2); L._decide(); await w(2.5); log_("choice shown %s" % (G.main.menus.root.get_child_count() > 0)); G.main.menus.shut(); L.ev("_go_up"); await w(9); log_("mission1 done=%s menus=%d" % [G.progress.mission1, G.main.menus.root.get_child_count()])
func trace_test(a: String, b: String) -> void: ## walks one creature between two markers and logs progress
	var L = G.level; for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	await w(.2); tp(L.m(b)); P().god = true; var c := Creature.spawn(L.m(a) + Vector3.UP * .1, Creature.HUNT); c.target = L.m(b)
	for i in 16:
		await w(.7); c.heard_t = 0; c.target = L.m(b)
		var ar := []
		for k in c.get_slide_collision_count(): ar.append(str(c.get_slide_collision(k).get_normal().snapped(Vector3.ONE * .1)) + c.get_slide_collision(k).get_collider().get_parent().name)
		log_("st=%d pos=%s v=%.1f d=%.1f %s next=%s" % [c.st, c.global_position.snapped(Vector3.ONE * .01), c.velocity.length(), c.global_position.distance_to(L.m(b)), ar, c.agent.get_next_path_position().snapped(Vector3.ONE * .01)])
func walktest(z0: float, yaw: float, secs: float) -> void: ## walks forward and reports what gets in the way
	await w(.5); ev("fwd", true); P().rotation.y = yaw
	for i in int(secs / .5):
		await w(.5); P().rotation.y = yaw; var ar := []
		for k in P().get_slide_collision_count(): var c = P().get_slide_collision(k); ar.append("%s n%s at%s" % [c.get_collider().get_parent().name, c.get_normal().snapped(Vector3.ONE * .1), c.get_position().snapped(Vector3.ONE * .01)])
		log_("p=%s v=%.1f %s" % [P().global_position.snapped(Vector3.ONE * .01), P().velocity.length(), ar])
	ev("fwd", false)
func fake_load(j: String, b: String, i: int) -> void:
	var L = G.level; tp(L.tag(j).global_position + Vector3(.9, 0, 0)); await w(.3)
	for q in ints(): if q == L.pick[j]: q.global_position = q.global_position
	await use("pick up the jack"); await w(.4); log_("carrying %s, who %s" % [P().carrying != null, L.who]); tp(L.m(b) + Vector3(0, 0, 1.6)); await w(.3)
	var it: Interact = L.base_i[i]; for z in 4: await use_i(it); await w(1.2)
	log_("braced %d strokes %s roof %.0f hp %.0f" % [L.braced(), L.strokes, L.roof, P().hp])
func use_i(i: Interact) -> void:
	var fired := false
	for r in [1.1, 1.4, .8, 1.9]:
		for a in 16:
			var c: Vector3 = i.global_position + Vector3(cos(a * TAU / 16) * r, 0, sin(a * TAU / 16) * r); var h: Dictionary = P()._floor_at(c, .4, 2.6)
			if h.is_empty() or not free_at(h.position + Vector3.UP * .03): continue
			tp(h.position); await w(.1); aim_at(i.global_position); await w(.1)
			if P().focus != i: continue
			if i.why_not() != "": log_("blocked " + i.prompt + ": " + i.why_not()); return
			ev("use", true); await w(i.hold + .3); ev("use", false); await w(.1); log_("held %.1fs: %s" % [i.hold, i.prompt]); return
	log_("NO SPOT " + i.prompt)
func swimto(a: Vector3, mx: float) -> void:
	var t := 0.0; var low := 100.0
	ev("fwd", true)
	while t < mx and Vector2(P().global_position.x - a.x, P().global_position.z - a.z).length() > .7:
		aim_at(Vector3(a.x, P().cam.global_position.y, a.z)); await get_tree().physics_frame; t += 1.0 / 60; low = minf(low, P().o2)
	ev("fwd", false); log_("swam to %s in %.1fs, breath low %.0f, now at %s depth %.2f chill %.0f" % [a.snapped(Vector3.ONE * .1), t, low, P().global_position.snapped(Vector3.ONE * .1), P().wd, P().chill])
func mission2() -> void:
	var L = G.level; P().god = true
	if L.cp == 5: L.survivor.god = true; await end2(); return
	await waitobj("FOLLOW THE TAPPING", 60); await w(2); tp(L.m("station")); await w(12); log_("cage y %.1f" % L.hoist.n.position.y); tp(L.m("r1")); await w(2); tp(L.m("j1")); await w(2); tp(L.m("west")); await w(2.0); log_("depth %.2f chill %.1f creatures %d" % [P().wd, P().chill, alive()]); tp(L.m("sh1")); await w(1); await waitobj("SLUICE GATE 1", 10); await use("gate 1"); await waitobj("TURBINE HALL", 40); await w(5); log_("cp %d west %.2f east %.2f creatures %d" % [L.cp, L.depth_at(Vector3(-20, -3, 35.4)) - 3, L.depth_at(Vector3(30, -5, 40)) - 5, alive()])
	tp(L.m("hall")); await waitobj("SLUICE GATE 2", 10); tp(L.m("g2")); await use("gate 2"); await waitobj("CULVERT", 40); await w(4); log_("cp %d grate gone %s" % [L.cp, L.grate.global_position.y > 1.0]); P().god = false; P().hp = 100; for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	tp(Vector3(26.0, -.3, 54.4)); P().chill = 0; ev("jump", true); await w(3.0); log_("floating: depth %.2f under %s" % [P().wd, P().under]); ev("jump", false); await w(1.6); await swimto(Vector3(25, 0, 58), 20); await swimto(L.m("pocket"), 25); ev("jump", true); await w(3.0); ev("jump", false); log_("in the pocket: under %s o2 %.0f hp %.0f y %.2f" % [P().under, P().o2, P().hp, P().global_position.y]); await swimto(Vector3(22.6, 0, 66), 9); await swimto(Vector3(20.2, 0, 68.2), 15); await swimto(Vector3(16.6, 0, 68.4), 15); await swimto(L.m("cist"), 15); log_("hp %.0f" % P().hp); P().god = true
	await waitobj("RELAY", 6); tp(L.m("relay")); await waitobj("RADIO", 5); tp(L.m("teodoor")); await waitobj("TEO", 25); var T: Survivor = L.survivor; await w(9); log_("teo at %.1f m, following %s, cp %d" % [T.global_position.distance_to(P().global_position), T.following, L.cp]); await waitobj("SLUICE GATE 3", 30); await use("gate 3"); await waitobj("GET TEO", 40); log_("cp %d cistern %.2f mother %s" % [L.cp, L.depth_at(Vector3(0, -9, 70)) - 9, is_instance_valid(L.mother)])
	T.god = true; tp(L.m("relay")); await w(8); log_("teo %.1f m" % T.global_position.distance_to(P().global_position)); await use("stay here"); await w(.5); log_("waits: %s" % (not T.following)); await use("follow me")
	# hurt him, get him up again
	T.god = false; T.hurt(300, Vector3.ZERO); await w(1); log_("teo down %s bar %s" % [T.down, L.hud.bar]); await use("get teo"); log_("teo up %s hp %.0f" % [not T.down, T.hp]); T.god = true
	for p in ["d1", "drain", "d4", "d5", "boiler"]:
		await walkto(L.m(p)); log_("at %s, teo %.1f m behind, y %.1f" % [p, T.global_position.distance_to(P().global_position), T.global_position.y])
	await end2()
func end2() -> void:
	var L = G.level; var T: Survivor = L.survivor
	await waitobj("BACK TO THE HOIST", 25); log_("cp %d door %s chill %.0f" % [L.cp, L.blast.open, P().chill]); for p in ["a4", "sh1", "a2", "j1", "station"]: await walkto(L.m(p))
	log_("teo %.1f m behind" % T.global_position.distance_to(P().global_position)); await waitobj("CALL", 5); await use("call the hoist"); await waitobj("EXTRACT", 90); log_("creatures %d cage %.2f" % [alive(), L.hoist.n.position.y]); tp(Vector3(.4, .1, .1)); await w(6); log_("lever: '%s'" % L._lever_gate()); await lever(); await w(6); log_("choice shown %s" % (G.main.menus.root.get_child_count() > 0)); G.main.menus.shut(); L.ev("_go_down_deep"); await w(14); log_("now in %s medkits %d" % [G.main.where, P().inv.medkit])
func walkto(a: Vector3) -> void: ## along the creature paths with the real forward key
	var path := NavigationServer3D.map_get_path(P().get_world_3d().navigation_map, P().global_position, a, true); var i := 1; var t := 0.0; var st := 0.0; var last := P().global_position; ev("fwd", true)
	while i < path.size() and t < 90.0:
		var d := path[i] - P().global_position; d.y = 0
		if d.length() < .5: i += 1; continue
		P().rotation.y = atan2(-d.x, -d.z); await get_tree().physics_frame; t += 1.0 / 60; st += 1.0 / 60
		if st > .8:
			if last.distance_to(P().global_position) < .2: ev("jump", true); await w(.15); ev("jump", false)
			st = 0.0; last = P().global_position
	ev("fwd", false); await w(.8); if Vector2(P().global_position.x - a.x, P().global_position.z - a.z).length() > 2.0: log_("walk ended short at %s for %s" % [P().global_position, a])
func mission3() -> void:
	var L = G.level; P().god = true
	if L.cp == 6: await w(3); tp(L.m("station")); await end3(); return
	if L.cp == 4: await face3(); return
	await waitobj("GROUND CONTROL", 60); await w(2); tp(L.m("station")); await w(12); tp(L.m("store")); await waitobj("BRACE", 8); log_("creatures %d" % alive())
	await fake_load("jack1", "b1", 0); await w(6); log_("cp %d" % L.cp); L.roof = 90.0; G.make_noise(P().global_position, 62.0, P()); await w(3); log_("roof after overload %.0f" % L.roof)
	var t := 0.0
	while L.shaking <= 0.0 and t < 70: await w(.25); t += .25
	log_("tremor after %.0fs, deaf %s bar %s" % [t, Creature.deaf, L.hud.bar.keys()]); var c := Creature.spawn(P().global_position + Vector3(6, .1, 0), Creature.HUNT); await w(1); var p0 := c.global_position; await w(2); log_("hunter moved %.2f during the tremor" % c.global_position.distance_to(p0)); while L.shaking > 0: await w(.2)
	log_("deaf after: %s" % Creature.deaf); await fake_load("jack2", "b2", 1); await w(5); log_("cp %d" % L.cp); await fake_load("jack3", "b3", 2); await waitobj("INTERLOCK", 15); log_("cp %d" % L.cp); tp(L.m("dout")); await use("turn the wheel"); await waitobj("DRILL FACE", 8); tp(L.m("mag")); await w(.5); if "sealed" in OS.get_cmdline_user_args(): await use("take the detonators")
	await face3()
func face3() -> void:
	var L = G.level; if "sealed" in OS.get_cmdline_user_args() and not L.caps: tp(L.m("mag")); await w(.4); await use("take the detonators")
	tp(L.m("cav")); await waitobj("BREACH", 10); await w(2); tp(L.m("edge")); await waitobj("DECIDE", 20); log_("creatures %d" % alive()); await use("blow the breach" if "sealed" in OS.get_cmdline_user_args() else "drop the transponder"); await waitobj("RUN" if L.breach == "sealed" else "GET OUT", 8); log_("cp %d breach %s bar %s" % [L.cp, L.breach, L.hud.bar.keys()]); var t1 := Time.get_ticks_msec()
	for p in ["vent", "g1", "ventin"]: await walkto(L.m(p))
	log_("ran out, y %.1f, clock %.0f left" % [P().global_position.y, L.cd_t]); await use("force the vent"); await w(2.8); tp(L.m("ventout")); await waitobj("BACK TO THE HOIST", 10); log_("cp %d" % L.cp); await w(3)
	for p in ["h3", "a5", "station"]: await walkto(L.m(p))
	await end3()
func end3() -> void:
	var L = G.level
	await use("call the hoist"); await waitobj("EXTRACT", 90); log_("creatures %d hp %.0f" % [alive(), P().hp]); tp(Vector3(.4, .1, .1)); await w(1); await lever(); await w(12); log_("over %s focus %s gate %s pos %s" % [L.over, P().focus, L._lever_gate() if is_instance_valid(L) else "", P().global_position]); log_("debrief %s m3 %s breach %s next %d" % [G.main.menus.root.get_child_count() > 0, G.progress.mission3, G.progress.breach, G.next()])
func lever() -> void: aim_at(G.level.hoist.lever.global_position); await w(.2); ev("use", true); await w(.2); ev("use", false)

func mission4() -> void:
	var L = G.level; P().god = true
	if L.cp == 5: await shelf4(); return
	await waitobj("QUIET FLOOR", 60); await w(2); tp(L.m("recep")); await w(3); tp(Vector3(0, .1, 22)); await w(3); tp(L.m("rec_in")); await waitobj("RESEARCH FILES", 15); log_("creatures %d, asleep %d, cp %d" % [alive(), get_tree().get_nodes_in_group("creature").filter(func(c): return c.drowsy).size(), L.cp])
	var awake := func() -> int: return get_tree().get_nodes_in_group("creature").filter(func(c): return not c.drowsy).size()
	ev("crouch", true)
	for p in ["records", "plant"]: await walkto(L.m(p))
	log_("crouched through records: %d awake" % awake.call()); tp(L.m("plantsw") + Vector3(0, -1.1, 1.0)); await use("ventilation fans"); await w(4); log_("covers %d bars %s" % [Creature.covers.size(), L.hud.bar.keys()])
	tp(L.m("t1")); await use("copy the file"); await w(28); log_("files %s awake %d cp %d" % [L.files, awake.call(), L.cp])
	tp(L.m("labsw") + Vector3(0, -.85, -1.1)); await use("centrifuge"); await w(3.5); tp(L.m("t2")); await use("copy the file"); await w(28); log_("files %s awake %d cp %d" % [L.files, awake.call(), L.cp])
	tp(L.m("kitsw") + Vector3(0, -1.05, -.6)); await use("kitchen extraction"); await w(3.5); tp(L.m("t3")); await use("copy the file"); await w(28); log_("files %s awake %d cp %d" % [L.files, awake.call(), L.cp])
	tp(L.m("sec")); await w(.5); tp(L.m("secsw") + Vector3(.5, -.95, 0)); await use("morning address"); await w(3.5); tp(L.m("clean")); await use("release code"); await w(20); log_("clean open %s awake %d" % [L.clean.open, awake.call()]); ev("crouch", false)
	tp(L.m("last")); await use("turn the wheel"); await w(3); await walkto(L.m("out")); await shelf4()
func shelf4() -> void:
	var L = G.level; await waitobj("END OF THE STATION", 10); log_("cp %d" % L.cp); await walkto(L.m("ledge"))
	for y in [.3, 1.0, 1.6]:
		var h: Dictionary = P()._hit(P().global_position + Vector3(0, y, 0), P().global_position + Vector3(0, y, 3)); log_("ahead %s" % str([h.position, h.collider.get_path()] if h else "clear"))
	await walkto(L.m("edge")); await waitobj("SURVEY CAGE", 40); await use("ring for the cage"); var t := 0.0
	while L.hoist.n.position.y > .05 and t < 60: await w(.5); t += .5
	log_("cage down after %.0f s, y %.2f" % [t, P().global_position.y]); await w(2); tp(L.tag("cage_e").global_position + Vector3(.2, .1, .2)); await w(1); log_("inside %s gate %s" % [L.hoist.inside(P().global_position), L._lever_gate()]); await lever(); await w(14); log_("debrief %s m4 %s next %d" % [G.main.menus.root.get_child_count() > 0, G.progress.mission4, G.next()])

func inf_n() -> String: var a := get_tree().get_nodes_in_group("infected"); return "%d infected, %d hunting" % [a.size(), a.filter(func(c): return c.st in [Creature.HUNT, Creature.ATTACK]).size()]
func until6(f: Callable, mx: float) -> void: var t := 0.0; while not f.call() and t < mx: await w(.25); t += .25
