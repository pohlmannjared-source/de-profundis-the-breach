extends "res://tools/econtest.gd"
# dev-only: something can crawl out of every burrow, and get from there to where it was meant to be
func _go() -> void:
	var L = G.level; P().god = true; L.lvl_t = 10.0; await w(.5)
	for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	await w(.2); var seen := []; Creature.deaf = false
	for k in L.L.marks:
		if not String(k).begins_with("ho_"): continue
		var n := String(k).substr(3); var o: Vector3 = L.m(k); if seen.any(func(q): return q.distance_to(o) < 1.0): continue
		seen.append(o); var c: Creature = L._wander(L.m(n), 1.0); var inn: Vector3 = L.m("hv_" + n); var was := c.global_position.distance_to(inn) < 1.0; var t := 0.0
		while c.hole.size() and t < 12.0:
			await w(.05); t += .05
			if absf(t - 3.0) < .02 and is_instance_valid(c):
				for z in c.get_slide_collision_count(): print("#   ", n, " ", z, " ", (c.get_slide_collision(z).get_position() - c.global_position).snapped(Vector3.ONE * .01), " ", c.get_slide_collision(z).get_normal().snapped(Vector3.ONE * .01), " ", c.get_slide_collision(z).get_collider().get_parent().name)
				var kc := KinematicCollision3D.new(); var dd: Vector3 = (c.hole[0] - c.global_position); dd.y = 0; var up_ := c.global_transform.translated(Vector3.UP * .06)
				if c.test_move(up_, dd.normalized() * .2, kc): print("#   ahead ", n, " ", (kc.get_position() - c.global_position).snapped(Vector3.ONE * .01), " n ", kc.get_normal().snapped(Vector3.ONE * .01), " ", kc.get_collider().get_parent().name)
				print("#  stuck ", n, " at ", c.global_position.snapped(Vector3.ONE * .01), " mouth ", o.snapped(Vector3.ONE * .01), " next ", c.hole[0].snapped(Vector3.ONE * .01), " st ", c.st, " v ", c.velocity.snapped(Vector3.ONE * .01))
		var at := c.global_position; for z in 3: await get_tree().physics_frame
		var q := NavigationServer3D.map_get_path(L.get_world_3d().navigation_map, at, L.m(n), true); var e: float = q[-1].distance_to(L.m(n)) if q.size() else 99.0
		ok(was and t < 8.9 and at.distance_to(o) < 1.6 and e < 2.2, "%-9s out in %.1f s, %.1f from the mouth, path ends %.1f from the mark" % [n, t, at.distance_to(o), e]); c.queue_free()
func mission1() -> void: await _go()
func mission2() -> void: await _go()
func mission3() -> void: await _go()
func mission4() -> void: await _go()
