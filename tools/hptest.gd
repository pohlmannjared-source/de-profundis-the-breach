extends Node
# dev-only: carbine hits needed per kind
func _ready() -> void:
	await get_tree().create_timer(1.5).timeout; G.player.god = true
	for k in 3:
		for hd in [false, true]:
			var c := Creature.spawn(Vector3(0, .1, 12), Creature.DORMANT, 0, k); await get_tree().physics_frame; var hp := c.hp; var n := 0
			while c.alive and n < 99: n += 1; c.take(G.WEAPONS.carbine.dmg, c.global_position, Vector3.FORWARD, hd)
			print("kind %d hp %.1f head %s: %d carbine hits" % [k, hp, hd, n]); c.queue_free()
	get_tree().quit()
