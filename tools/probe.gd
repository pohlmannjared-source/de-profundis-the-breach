extends Node
# dev-only: floor and headroom along lines. args: probe line=x0,z0,x1,z1,y
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().create_timer(1.5, true).timeout; var L = G.level; var P: Player = G.player
	if L.get("grate"): L.grate.queue_free()
	if L.L.tags.has("dbar"): L.blast.swing(); await get_tree().create_timer(3.5, true).timeout
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("line="): continue
		var q := x.substr(5).split_floats(","); var s := ""; var a := Vector3(q[0], q[4], q[1]); var b := Vector3(q[2], q[4], q[3]); var n := int(a.distance_to(b) / .4); var y := q[4]
		for i in n + 1:
			var p := a.lerp(b, i / float(n)); p.y = y; var d := P._hit(p + Vector3.UP * .5, p + Vector3.DOWN * 4); if d.is_empty(): s += " HOLE"; continue
			var u := P._hit(d.position + Vector3.UP * .1, d.position + Vector3.UP * 8); y = d.position.y; var nv := NavigationServer3D.map_get_closest_point(P.get_world_3d().navigation_map, d.position); var off := Vector2(nv.x - p.x, nv.z - p.z).length(); if off > .05: s += "!%.1f" % off
			s += " %.2f/%.1f" % [y, (u.position.y - y) if u else 99.0]
		print(x, "\n  ", s)
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("path="): continue
		var q := x.substr(5).split_floats(","); print(x, " -> ", NavigationServer3D.map_get_path(P.get_world_3d().navigation_map, Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), true))
	get_tree().quit()
