extends Node
func _ready() -> void:
	await get_tree().create_timer(3.0).timeout; var P = G.player; var L = G.level; var map: RID = P.get_world_3d().navigation_map
	for x in [19.8, 20.2, 20.6, 20.8, 21.0, 21.2, 21.5, 21.8, 22.2, 23.0]:
		var s := ""
		for z in [11.3, 12.0, 12.7]: var h: Dictionary = P._hit(Vector3(x, 2.2, z), Vector3(x, -2, z)); s += "%.2f " % h.position.y if h else "hole "
		var q := NavigationServer3D.map_get_closest_point(map, Vector3(x, 0, 12)); print("x %.1f  %s  nav off %.2f  y %.2f" % [x, s, Vector2(q.x - x, q.z - 12).length(), q.y])
	for a in [["bay", "shedin"], ["shedin", "sheds"], ["sheds", "plane"], ["lock", "yard"], ["yard", "gin"], ["mid", "rin"], ["crew", "mess"], ["kitc", "cold"], ["station", "ops"], ["ops", "crew"], ["plane", "hold"]]:
		var p := NavigationServer3D.map_get_path(map, L.m(a[0]), L.m(a[1]), true); print(a, " ", p[-1].distance_to(L.m(a[1])) if p.size() else "none", " ", p[-1] if p.size() else "")
	for a in [["gdoor","mid"],["mid","rdoor"],["rdoor","mid"],["mid","plane"]]: print(a, NavigationServer3D.map_get_path(map, L.m(a[0]), L.m(a[1]), true))
	get_tree().quit()
