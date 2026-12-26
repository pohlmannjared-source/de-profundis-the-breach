@tool
extends EditorScenePostImport
# Swaps the plain materials that come in with a .glb for the shared ones in res://materials.
func _post_import(scene: Node) -> Object:
	_walk(scene); return scene
func _walk(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m == null: continue
			var p := "res://materials/%s.tres" % String(m.resource_name).get_slice(".", 0)
			if ResourceLoader.exists(p): n.mesh.surface_set_material(i, load(p))
	for c in n.get_children(): _walk(c)
