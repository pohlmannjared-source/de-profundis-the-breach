extends Node
# dev-only: can a creature path between all areas? and are the creature marks clear of walls
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().create_timer(2.0, true).timeout; var L = G.level; var mp: RID = L.get_world_3d().navigation_map; var bad := []; var low := 0
	for k in L.L.marks:
		if k in ["cr_climb", "rap", "start"]: continue
		var p: Vector3 = L.m(k); var from: Vector3 = L.m("rap_bot") + Vector3(-1.5, 0, 0) if p.y < -8 and G.main.where == "mission1" else L.m("station"); if p.y < -8: low += 1
		var path := NavigationServer3D.map_get_path(mp, from, p, true); var e: Vector3 = path[-1] if path.size() > 0 else Vector3.INF; var d := Vector2(e.x - p.x, e.z - p.z).length()
		if d > (.9 if k.begins_with("cr_") or k.length() == 2 else 2.2): bad.append("%s off by %.1f" % [k, d])
	print("nav marks checked ", L.L.marks.size(), " low ", low, " unreachable: ", bad); get_tree().quit()
