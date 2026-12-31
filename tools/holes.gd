extends Node
# dev-only: height map of the floor around a point, and gaps a player could drop into. args: level=.. holes
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().create_timer(1.5, true).timeout; var P: Player = G.player; P.set_physics_process(false); P.collision_layer = 0; var L = G.level; if G.main.where == "mission1": L.hoist.n.position.y = 0.0; L.hoist.set_physics_process(false); L.hoist.set_process(false)
	await get_tree().physics_frame; await get_tree().physics_frame
	for z in range(10, 60, 2):
		var s := "z=%4.1f " % (z * .1)
		for x in range(-28, 30, 4): var h := P._hit(Vector3(x * .1, 1.4, z * .1), Vector3(x * .1, -9, z * .1)); s += "%6s" % ("%.2f" % h.position.y if h else "----")
		print(s)
	get_tree().quit()
