extends SceneTree
func _init() -> void:
	var n: NavigationMesh = load("res://assets/levels/mission2_nav.res"); var map := NavigationServer3D.map_create(); NavigationServer3D.map_set_active(map, true); NavigationServer3D.map_set_cell_size(map, .1); NavigationServer3D.map_set_cell_height(map, .1); var r := NavigationServer3D.region_create(); NavigationServer3D.region_set_map(r, map); NavigationServer3D.region_set_navigation_mesh(r, n)
	for i in 4: await physics_frame
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/mission2.json"))
	var at := func(k): var p = d.marks[k].p; return Vector3(p[0], p[1], p[2])
	for q in [["start","h1"],["h1","bunks"],["bunks","court"],["court","dhouse"],["court","h3"],["h3","j2"],["j2","man_at"],["man_at","h4"],["man_at","man_home"],["j2","court"],["back_at","court"]]:
		var path := NavigationServer3D.map_get_path(map, at.call(q[0]), at.call(q[1]), true)
		print(q, " end off by ", "none" if path.is_empty() else str(snappedf(Vector2(path[-1].x - at.call(q[1]).x, path[-1].z - at.call(q[1]).z).length(), .1)))
	quit()
