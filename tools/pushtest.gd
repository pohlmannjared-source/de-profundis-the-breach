extends Node
# dev-only: walks into every wall of the cage and off the awkward perches with real input
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); var L = G.level; var P: Player = G.player; P.god = true; L.set_physics_process(false); if G.main.where == "mission1": L.hoist.goal = 0.0; if G.main.where == "mission1": L.hoist.n.position.y = 0.0; L.hoist.set_physics_process(false); L.hoist.set_process(false)
	P.riding = false; P.frozen = false; await w(.3)
	var bl: Node3D = L.blast; var c := bl.global_position; var ax: Vector3 = (L.m("door_in") - L.m("door_out")); ax.y = 0; ax = ax.normalized(); var sd := ax.cross(Vector3.UP)
	for o in [-.8, -.5, -.2, 0.0, .3, .7, .9]:
		P.global_position = c - ax * 1.6 + sd * o + Vector3.UP * .1; P.velocity = Vector3.ZERO; P.face(P.global_position + ax); await w(.1); Input.action_press("fwd"); Input.action_press("jump"); await w(1.8); Input.action_release("fwd"); Input.action_release("jump"); print("closed door off %.1f past=%.2f (must be < 0)" % [o, (P.global_position - c).dot(ax)])
	if G.main.where != "mission1": get_tree().quit(); return
	for s in [Vector3(0, .1, 0), Vector3(1.0, .1, -.5), Vector3(-1.0, .1, -.5), Vector3(.7, .6, 19.5), Vector3(1.5, .6, 19.5), Vector3(-2.3, .7, 8.2), Vector3(2.5, .1, 2.0), Vector3(-2.5, .1, 2.0)]:
		var o := ""
		for a in 8: P.global_position = s; P.velocity = Vector3.ZERO; P.rotation.y = a * PI / 4; await w(.1); Input.action_press("fwd"); await w(1.6); Input.action_release("fwd"); o += " %s" % P.global_position.snapped(Vector3.ONE * .1)
		print("from %s ->%s" % [s, o])
	get_tree().quit()
