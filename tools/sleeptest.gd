extends "res://tools/econtest.gd"
# dev-only: is everybody asleep on open floor, with room to get up and a way out? Sleepers, burrow mouths and anything else that spawns on Mission 4
const BODY := {0: [.42, 1.3, .74], 1: [.25, .78, .42], 2: [.64, 2.0, 1.1]}   ## half width, length, height asleep, measured from the pose
func mission4() -> void:
	var L = G.level; P().god = true; P().riding = false; await w(.6); var cs := get_tree().get_nodes_in_group("creature"); for c in cs: c.set_physics_process(false)
	var map := P().get_world_3d().navigation_map; var sp := P().get_world_3d().direct_space_state; var bad := 0; var n := 0; var not_c: Array = cs.map(func(c): return c.get_rid())
	var ks: Array = L.L.marks.keys().filter(func(k): return k == "mid" or (k.length() > 1 and k[0] in ["z", "y"] and k.substr(1).is_valid_int()) or k.begins_with("fr") or k.begins_with("ho_")); ks.sort()
	for k in ks:
		var kind := 2 if k == "mid" else 0 if k[0] == "y" else 1; var p: Vector3 = L.m(k); var yaw := float(hash(k) % 628) * .01; var hit := touch(sp, p, yaw, kind, not_c); var why := ""
		if hit != "" and not k.begins_with("ho_"): why += "touches " + hit
		var q := NavigationServer3D.map_get_closest_point(map, p); if q.distance_to(p) > .55 and not k.begins_with("ho_"): why += "  %.2f m off the paths" % q.distance_to(p)
		for goal in ["cv1", "cant"]:
			var path := NavigationServer3D.map_get_path(map, p, L.m(goal), true)
			if path.is_empty() or path[-1].distance_to(L.m(goal)) > .8: why += "  no way to " + goal
		n += 1
		if why != "":
			bad += 1; var best := Vector3.INF
			for i in range(1, 400): # the nearest place where it would do
				var c := p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(float(i)) * .11; var m := NavigationServer3D.map_get_closest_point(map, c)
				if Vector2(m.x - c.x, m.z - c.z).length() < .06 and touch(sp, c, yaw, kind, not_c) == "" and way(map, c, L.m("cv1")): best = c; break
			print("#  FIX %s %s  ->  %s   %s" % [k, p, "none" if best == Vector3.INF else "(%.2f, %.2f)" % [best.x, -best.z], why])
	ok(bad == 0, "%d places to sleep or come out of, %d of them bad" % [n, bad])
	for c in cs: c.queue_free()
	# and every kind can walk away from where it lies: wake a few that are most hemmed in
	await w(.2); var slow := 0; var tried := 0
	for k in ks:
		if k.begins_with("ho_") or k.begins_with("fr"): continue
		var kind := Creature.MATRIARCH if k == "mid" else Creature.ADULT if k[0] == "y" else Creature.RUNT; var c := Creature.spawn(L.m(k) + Vector3.UP * .06, Creature.HUNT, float(hash(k) % 628) * .01, kind); c.target = L.m("cv1") if L.m(k).z < 47.0 else L.m("cv4") if L.m(k).x < 0 else L.m("cv3") if L.m(k).distance_to(L.m("cv3")) > 6.0 else L.m("cant")
		var a := c.global_position; await w(2.2); tried += 1; if c.global_position.distance_to(a) < 1.2: slow += 1; print("#  %s got only %.2f m in two seconds, to %s" % [k, c.global_position.distance_to(a), c.global_position])
		c.queue_free(); await w(.05)
	ok(slow == 0, "%d got up and left, %d could not" % [tried - slow, slow])
func touch(sp: PhysicsDirectSpaceState3D, p: Vector3, yaw: float, kind: int, skip: Array) -> String:
	var b: Array = BODY[kind]; var x := BoxShape3D.new(); x.size = Vector3(b[0] * 2.0, b[2], b[1]); var q := PhysicsShapeQueryParameters3D.new(); q.shape = x; q.transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3.UP * (b[2] * .5 + .12)); q.exclude = skip + [P().get_rid()]; q.collision_mask = 1
	for h in sp.intersect_shape(q, 4): return "%s" % (h.collider.get_parent().name if h.collider.get_parent() else h.collider.name)
	return ""
func way(map: RID, a: Vector3, b: Vector3) -> bool: var q := NavigationServer3D.map_get_path(map, a, b, true); return not q.is_empty() and q[-1].distance_to(b) < .8
