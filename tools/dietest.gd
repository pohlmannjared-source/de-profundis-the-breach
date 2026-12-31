extends Node
# dev-only: kills creatures in different states and measures how much the head still moves
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); G.player.god = true
	for st in [Creature.WANDER, Creature.HUNT, Creature.ATTACK, Creature.DORMANT]:
		var c := Creature.spawn(Vector3(0, .1, 14), st, 0); await w(.8); c.rig.flinch = 1.0; c.rig.alert = 1.0; c.die(); await w(.4); var a: Vector3 = c.rig.mouth(); var early := 0.0; for i in 30: await get_tree().process_frame; early = maxf(early, c.rig.mouth().distance_to(a)); a = c.rig.mouth()
		await w(3.0); a = c.rig.mouth(); var q: Quaternion = c.rig.sk.get_bone_pose_rotation(c.rig.ids.head); var mx := 0.0; var rot := 0.0
		for i in 90: await get_tree().process_frame; mx = maxf(mx, c.rig.mouth().distance_to(a)); rot = maxf(rot, q.angle_to(c.rig.sk.get_bone_pose_rotation(c.rig.ids.head)))
		print("state %d dead=%.2f head moves %.4f m, turns %.4f rad" % [st, c.rig.dead, mx, rot]); c.queue_free(); await w(.2)
	get_tree().quit()
