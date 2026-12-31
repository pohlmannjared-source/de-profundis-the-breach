extends Node
# dev-only: do swimming bodies ever poke into the roof? walks every kind along flooded routes at each water state
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().create_timer(1.5, true).timeout; var L = G.level; var P: Player = G.player; P.god = true; P.set_physics_process(false); L.over = true; P.global_position = Vector3(0, 60, 0)
	if L.grate: L.grate.queue_free(); L.grate = null
	L.opened[1] = true; var routes := [["j1", "west", "a2", "sh1", "a4", "boiler"], ["j1", "east", "hall", "b4", "culv", "pocket", "cist", "c1", "c4"], ["relay", "d1", "drain", "d4", "d5", "boiler"]]; var sv: Survivor = L.survivor
	var bad := {}; var worst := 0.0; var n := 0; var swam := 0
	for state in [0, 1, 2, 4]:
		for q in get_tree().get_nodes_in_group("water"): q.global_position.y = L.WL[q.get_meta("id")][state]
		for r in routes:
			for kind in 4:
				var c: Node3D
				if kind < 3: c = Creature.spawn(L.m(r[0]) + Vector3.UP * .1, Creature.SCRIPT, 0, kind); c.hearing = 0
				else: sv.global_position = L.m(r[0]) + Vector3.UP * .1; sv.found = true; sv.god = true; c = sv
				for k in r.slice(1):
					var path := NavigationServer3D.map_get_path(c.get_world_3d().navigation_map, c.global_position, L.m(k), true)
					for i in path.size() - 1:
						var d := path[i].distance_to(path[i + 1]); var m := maxi(1, int(d / .06))
						for z in m: # moved at running pace; the roof has to be noticed in time
							var f := P._hit(path[i].lerp(path[i + 1], z / float(m)) + Vector3.UP * .8, path[i].lerp(path[i + 1], z / float(m)) + Vector3.DOWN * 1.5); if f.is_empty(): continue
							c.global_position = f.position; var dir := path[i + 1] - path[i]; if Vector2(dir.x, dir.z).length() > .05: c.rotation.y = atan2(-dir.x, -dir.z)
							if kind < 3: c._float(1.0 / 60)
							else: c._float(1.0 / 60, L.depth_at(c.global_position))
							if z % 6 != 0: continue
							n += 1; if c.lift > .05: swam += 1
							var size: float = 1.45 if kind == 3 else 1.0 * float(c.K.size); var top := P._hit(f.position + Vector3.UP * .15, f.position + Vector3.UP * (c.lift + 1.2 * size))
							if top and c.lift > 0.0: var over: float = f.position.y + c.lift + 1.2 * size - top.position.y; worst = maxf(worst, over); var key := "%s state %d kind %d" % [k, state, kind]; bad[key] = maxf(bad.get(key, 0.0), over)
					await get_tree().physics_frame
				if kind < 3: c.queue_free()
	print("checked ", n, " swimming ", swam, " through the roof ", bad.size(), " places, worst %.2f m" % worst); for b in bad: print("  %s  %.2f" % [b, bad[b]])
	get_tree().quit()
