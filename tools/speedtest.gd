extends "res://tools/econtest.gd"
# dev-only: walks every tunnel and room and reports anywhere the legs go faster than they should
func _go() -> void:
	var L = G.level; P().god = true; L.lvl_t = 10.0; await w(.5); for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	Creature.deaf = true; var map = L.get_world_3d().navigation_map; var ks: Array = L.L.marks.keys().filter(func(k): return String(k).substr(0, 3) not in ["hv_", "hb_"] and not NavigationServer3D.map_get_closest_point(map, L.m(k)).distance_to(L.m(k)) > .7)
	var worst := []; var tot := 0.0; var fast := 0; var n_ := 0; var steps := 0
	for i in ks.size() - 1:
		var path := NavigationServer3D.map_get_path(map, L.m(ks[i]), L.m(ks[i + 1]), true); if path.size() < 2: continue
		await tp(path[0] + Vector3.UP * .1); var len_ := 0.0; var a := P().global_position; var t := 0.0; var win := []
		ev("fwd", true); ev("sprint", i % 2 == 0)
		for q in path.slice(1):
			var t1 := 0.0
			while Vector2(q.x - P().global_position.x, q.z - P().global_position.z).length() > .35 and t1 < 6.0 and len_ < 26.0:
				var d: Vector3 = q - P().global_position; P().rotation.y = atan2(-d.x, -d.z); await get_tree().physics_frame; var dt := 1.0 / 60; t += dt; t1 += dt
				var b := P().global_position; var m := Vector2(b.x - a.x, b.z - a.z).length(); a = b; len_ += m; win.append(m); if win.size() > 15: win.pop_front()
				if win.size() == 15 and t > .6:
					var v: float = win.reduce(func(x, y): return x + y) / .25; n_ += 1; var top: float = (5.0 if i % 2 == 0 else 2.9) * 1.12
					if v > top * 1.04: fast += 1; if worst.all(func(z): return z[1].distance_to(b) > 4.0 or z[0] < v): worst = worst.filter(func(z): return z[1].distance_to(b) > 4.0); worst.append([v / top, b])
			if t1 >= 6.0: break
		ev("fwd", false); ev("sprint", false)
	worst.sort_custom(func(x, y): return x[0] > y[0]); print("#  %d places too fast, %.1f%% of the time" % [worst.size(), 100.0 * fast / maxi(1, n_)])
	for z in worst.slice(0, 8): print("#  %.2f x at %s" % [z[0], z[1].snapped(Vector3.ONE * .1)])
	ok(worst.is_empty(), "walking speed")
func hub() -> void: await _go()
func mission1() -> void: await _go()
func mission2() -> void: await _go()
func mission3() -> void: await _go()
func mission4() -> void: await _go()
