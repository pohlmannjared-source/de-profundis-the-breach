extends Node
## dev-only: makes every vision happen and go away again
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Engine.time_scale = 4.0; await w(2.0); var l = G.level; var p: Player = G.player; var mi: Mind = l.mind
	mi.strain = .9; mi.walkers = true; mi.cd = 1e9
	p.global_position = Vector3(0, .05, -30); p.rotation.y = 0.0; await w(1.0)
	for k in ["voice", "steps", "wall"]: print("MIND ", k, " ", mi.force(k))
	p.rotation.y = PI; await w(1.0); print("MIND figure ", mi.force("figure"), " ghost=", mi.ghost != null)
	if mi.ghost: p.face(mi.ghost.global_position + Vector3.UP * 1.6)
	await w(8.0); print("MIND figure gone=", mi.ghost == null)
	print("MIND walker ", mi.force("walker")); await w(40.0); print("MIND walker gone=", mi.ghost == null, " hp=", p.hp)
	if mi.wall: p.global_position = mi.wall.global_position + Vector3(0, .05, .5); await w(1.0); print("MIND wall gone=", mi.wall == null)
	print("MIND strain=%.2f stress=%.2f" % [mi.strain, p.stress]); get_tree().quit()
