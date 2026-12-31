extends SceneTree
# dev-only: writes the bones of a sleeping creature, for the far-off copies
func _initialize() -> void:
	var r = load("res://scripts/creature_rig.gd").new(); root.add_child(r); r.crouch = 2.15; r.look = Vector2(.35, .30); r.jaw = .15
	for i in 5: await process_frame
	var o := {}; r.t = 1.0; r._process(.01)
	for i in r.sk.get_bone_count():
		var a: Transform3D = r.sk.get_bone_global_pose(i) * r.sk.get_bone_global_rest(i).affine_inverse(); o[r.sk.get_bone_name(i)] = [a.basis.x.x, a.basis.y.x, a.basis.z.x, a.origin.x, a.basis.x.y, a.basis.y.y, a.basis.z.y, a.origin.y, a.basis.x.z, a.basis.y.z, a.basis.z.z, a.origin.z]
	var f := FileAccess.open("/tmp/pose.json", FileAccess.WRITE); f.store_string(JSON.stringify(o)); f.close(); quit()
