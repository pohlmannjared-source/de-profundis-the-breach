extends Node
# dev-only: walks the whole mission along creature paths with the real forward key. args: hike [slow]
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func ev(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); var L = G.level; var P: Player = G.player; P.god = true; L.set_process(false); L.over = true
	for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	L.hoist.set_physics_process(false); L.hoist.n.position.y = 0.0; L.hoist.gate(true); L.blast.swing(); L.fuse = true; if L.get("survivor"): L.survivor.queue_free(); L.survivor = null
	await w(4.0); P.riding = false; P.frozen = false; var mp: RID = L.get_world_3d().navigation_map; var total := 0.0; var bad := 0
	var R := {"mission1": [["hoist", "station", "j1", "q4", "quarters", "q1", "q3", "q2", "q1", "pump", "fuse", "p4", "p2", "p1", "p3", "cr_west", "gen", "cr_gen", "j1", "door_out", "door_in", "camp", "s4", "sort", "s1", "winch", "s5", "s2", "sort", "camp", "rap_top"], ["rap_bot", "cr_d2", "cr_d3", "cradle", "n7", "n4", "n2", "nest", "rec", "n5", "n3", "nestin", "n8", "rap_bot"], ["camp", "crawl", "exit", "station", "hoist"]],
		"mission2": [["hoist", "station", "r1", "j1", "r2", "west", "a2", "a3", "sh1", "g1", "a4", "boiler", "a5", "bar", "boiler", "sh1", "j1", "east", "hall", "b1", "b2", "b3", "b4", "culv", "pocket", "cist", "c1", "c2", "c3", "c5", "c4", "c5", "walk", "bar", "walk", "relay", "d2", "teodoor", "teo", "teodoor", "d3", "g3", "d3", "d2", "d1", "drain", "d4", "d5", "boiler"]],
		"mission3": [["hoist", "station", "a6", "store", "a6", "h1", "a1", "b1", "a2", "a3", "a4", "c5", "h2", "c1", "c3", "mess", "c4", "c3", "b2", "c2", "e1", "mid", "e2", "d2", "b3", "d1", "d3", "mag", "d4", "d3", "h3", "d5", "a5", "h1", "h3", "e2", "dout", "din", "incl", "cav", "f1", "f2", "f3", "q1", "edge", "up", "box", "f5", "f4", "f6", "vent", "g1", "ventin"], ["ventin", "ventout", "h3", "station", "hoist"]]}
	for d_ in ["dmain", "dvent"]: if L.L.tags.has(d_): Bulkhead.wrap(L.tag(d_)).swing()
	for w_ in get_tree().get_nodes_in_group("water"): if "wet" not in OS.get_cmdline_user_args(): w_.global_position.y = -40.0
	if "grate" in L and L.grate: L.grate.queue_free(); L.grate = null
	for leg in R[G.main.where]:
		if leg[1] == "crawl": L.collapse()
		P.global_position = L.m(leg[0]) + Vector3(-1.0 if leg[0] == "rap_bot" else 0.0, .08, 0); P.velocity = Vector3.ZERO; await w(.3)
		for k in leg.slice(1):
			var goal: Vector3 = L.m(k); var path := NavigationServer3D.map_get_path(mp, P.global_position, goal, true); var i := 1; var stuck := 0.0; var last := P.global_position; var t := 0.0; var len := 0.0; var hops := 0
			for q in path.size() - 1: len += path[q].distance_to(path[q + 1])
			P.chill = 0.0; P.crouch_toggle = G.main.where == "mission1" and k in ["crawl", "exit"]; ev("fwd", true)
			while i < path.size() and t < len / 1.0 + 8.0:
				var d := path[i] - P.global_position; d.y = 0
				if d.length() < .45: i += 1; continue
				P.crouch_toggle = P.crouch_toggle or hops >= 2; P.rotation.y = atan2(-d.x, -d.z); await get_tree().physics_frame; t += 1.0 / 60; stuck += 1.0 / 60
				if stuck > .8:
					if P.global_position.distance_to(last) < .25: hops += 1; print("   stuck near ", P.global_position.snapped(Vector3.ONE * .01), " heading ", d.normalized().snapped(Vector3.ONE * .1), " hit ", str(P._hit(P.global_position + Vector3.UP * .3, P.global_position + Vector3.UP * .3 + d.normalized()).get("collider", "?")), " fl ", P._floor_at(P.global_position + d.normalized() * .4, .6, .6).get("position", "?")); ev("jump", true); await w(.1); ev("jump", false); await w(.9)
					last = P.global_position; stuck = 0.0
			ev("fwd", false); total += len; var off := Vector2(goal.x - P.global_position.x, goal.z - P.global_position.z).length(); var fine := off < 2.6
			if not fine: bad += 1; P.global_position = goal + Vector3.UP * .1
			if not fine or hops > 0: print("%s to %-9s %5.1f m in %4.1f s, hops %d, ended %.1f away at %s" % ["ok  " if fine else "BAD ", k, len, t, hops, off, P.global_position.snapped(Vector3.ONE * .1)])
	print("hiked %.0f m, bad legs %d" % [total, bad]); get_tree().quit()
