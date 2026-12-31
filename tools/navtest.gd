extends Node3D
func _ready():
	var n := NavigationRegion3D.new(); n.navigation_mesh = load("res://assets/levels/mission1_nav.res"); add_child(n); var mk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/mission1.json")).marks
	for i in 5: await get_tree().physics_frame
	var mp := get_world_3d().navigation_map; var ab := AABB(); var vs := n.navigation_mesh.get_vertices(); for v in vs: ab = ab.expand(v)
	print("nav aabb ", ab)
	for p in [["station", "j1"], ["j1", "cr_west"], ["cr_west", "gen"], ["j1", "door_out"], ["door_in", "camp"], ["camp", "byp"], ["byp", "crawl"], ["crawl", "gas"], ["gas", "exit"], ["exit", "station"], ["rap_bot", "rec"], ["cr_d2", "rec"], ["door_out", "door_in"], ["cr_h2", "station"]]:
		var a := LevelLoader.v3(mk[p[0]].p); var b := LevelLoader.v3(mk[p[1]].p); var q := NavigationServer3D.map_get_path(mp, a, b, true); var e: Vector3 = q[q.size() - 1] if q.size() else Vector3.INF; print(p, " gap_start %.2f gap_end %.2f pts %d end %s" % [q[0].distance_to(a) if q.size() else -1.0, e.distance_to(b), q.size(), e])
	get_tree().quit()
