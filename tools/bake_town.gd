extends SceneTree
## godot --headless -s tools/bake_town.gd -- <level>   : walkable mesh from the level's solid boxes
func _init() -> void:
	var file: String = OS.get_cmdline_user_args()[0]; var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/%s.json" % file))
	var n := NavigationMesh.new(); n.cell_size = .1; n.cell_height = .1; n.agent_radius = .3 if file == "mission2" else .4; n.agent_height = 1.9; n.agent_max_climb = .2
	var src := NavigationMeshSourceGeometryData3D.new()
	var add := func(c: Vector3, s: Vector3, rot: float):
		var b := BoxMesh.new(); b.size = s; src.add_mesh(b, Transform3D(Basis(Vector3.UP, rot), c))
	for b in d.boxes: add.call(Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2]), 0.0)
	var SIZE := {"barrel_": Vector3.ONE, "cot": Vector3(.86, .66, 2.04), "table": Vector3(1.5, .9, .76), "generator": Vector3(2.3, 2.6, 1.0), "lockers": Vector3(1.28, 1.95, .55), "crate": Vector3(1.02, .53, .65), "barrel": Vector3(.6, .88, .6), "seat": Vector3(1.7, .47, .42)}
	for p in d.props:
		if SIZE.has(p.n): var s: Vector3 = SIZE[p.n]; add.call(Vector3(p.p[0], p.p[1] + s.y * .5, p.p[2]), s, deg_to_rad(p.r))
	NavigationServer3D.bake_from_source_geometry_data(n, src)
	print("polygons ", n.get_polygon_count()); ResourceSaver.save(n, "res://assets/levels/%s_nav.res" % file); quit()
