extends Node
## Plays basic training through, faking the key presses, and reports each step.
func _ready() -> void: _run.call_deferred()
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func _run() -> void:
	await w(2.0); var L: Drill = G.level; var p: Player = G.player
	var at := func(v: Vector3): p.global_position = v + Vector3.UP * .05; p.velocity = Vector3.ZERO
	var step := func(title: String):
		var n := 0
		while not title in L.hud.l_obj.text.to_lower() and n < 600: n += 1; await w(.1)
		print("step ", title, " ", "ok" if n < 600 else "STUCK " + L.hud.l_obj.text)
	await step.call("movement"); at.call(Vector3(-3.5, 0, 4.5))
	await step.call("keep low"); p.crouch_toggle = true; at.call(Vector3(3.5, 0, 4.5))
	await step.call("obstacle"); at.call(Vector3(0, 0, 2.2)); p.rotation.y = 0; await w(.8)
	var ledge := p.find_ledge(p.global_position, -p.global_basis.z); print("ledge ", ledge.size() > 0); if ledge.size() > 0: p._mantle_start(ledge)
	await step.call("torch"); p.used.emit("torch")
	await step.call("weapons"); for t in L.steel: t.bullet(40, t.global_position, Vector3.FORWARD, null)
	await step.call("reload"); p.used.emit("reload")
	await step.call("close"); at.call(Vector3(0, 0, -.3)); p.face(Vector3(0, 0, -1.4)); await w(.3); p.select(p.slots.find(p.side)); await w(.8); p.head.rotation.x = -.35; await w(.2); p._cleave("wrench", G.WEAPONS.wrench, false); print("wrench hit ", not L.near_plate.up)
	await step.call("noisemaker"); p.used.emit("noisemaker")
	await step.call("first aid"); p.used.emit("medkit")
	await step.call("complete")
	var n := 0
	while G.main.where != "hub" and n < 900: n += 1; await w(.1)
	print("back in camp ", G.main.where == "hub", " saved ", G.progress.drill); get_tree().quit()
