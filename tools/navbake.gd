extends Node3D
# dev-only: bakes the creature navigation mesh for a level
func _ready():
	var L := LevelLoader.new(); add_child(L); var h := Node3D.new(); add_child(h); L.build("mission1", h)
	var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.cell_size = .2; nm.cell_height = .1; nm.agent_radius = .4; nm.agent_height = 1.1; nm.agent_max_climb = .4; nm.agent_max_slope = 52; nm.edge_max_error = 1.4
	for t in ["cage_m", "door04"]: L.tags[t][0].get_parent().remove_child(L.tags[t][0])
	await get_tree().physics_frame; var s := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(nm, s, h); NavigationServer3D.bake_from_source_geometry_data(nm, s); print("nav polys ", nm.get_polygon_count(), " err ", ResourceSaver.save(nm, "res://assets/levels/mission1_nav.res")); get_tree().quit()
