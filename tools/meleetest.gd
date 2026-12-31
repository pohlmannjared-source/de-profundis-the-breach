extends Node
## Every melee sidearm: equips, shows in the hand, charges, lands a charged blow, and how many blows to the arm break him.
func _ready() -> void: _run.call_deferred()
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func _run() -> void:
	await w(2.0); var L = G.level; var p: Player = G.player; p.god = true
	for id in G.SIDES:
		if id == "pistol": continue
		var l: Dictionary = G.DEFAULT.duplicate(true); l.side = id; p.equip(l); p.disarm(false); p.select(p.slots.find(id)); await w(.8)
		Input.action_press("fire"); await w(float(G.WEAPONS[id].get("charge", .45)) + .4); var full := p.hud.charge; Input.action_release("fire"); await w(.15); var st := p.state; await w(2.0)
		var n := 0; var m := LongMan.new(); m.position = Vector3(0, 0, 0); L.add_child(m); await w(.2); m.awake = true
		while not m.broken and n < 20: n += 1; m.blow(id, true, m.global_position + Vector3.UP, Vector3.FORWARD, "arm")
		var q := 0; var m2 := LongMan.new(); L.add_child(m2); await w(.2); m2.awake = true
		while not m2.broken and q < 30: q += 1; m2.blow(id, false, m2.global_position + Vector3.UP, Vector3.FORWARD, "arm")
		print("MELEE %s charge=%.2f released_as=%s charged_blows=%d quick_blows=%d" % [id, full, st, n, q]); m.queue_free(); m2.queue_free(); await w(.3)
	get_tree().quit()
