extends Node
# dev-only: real mouse motion through each way into a level; logs whether the view turns
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func probe(tag_: String) -> void:
	if not is_instance_valid(G.player): print(tag_, " no player"); return
	var a: float = G.player.rotation.y; for i in 6: OS.execute("xdotool", ["mousemove_relative", "--", "40", "0"]); await w(.05)
	var d := "GONE" if not is_instance_valid(G.player) else "%.3f" % absf(G.player.rotation.y - a)
	var ahead := 0.0; if is_instance_valid(G.player): var q := PhysicsRayQueryParameters3D.create(G.player.cam.global_position, G.player.cam.global_position + Vector3(-sin(a), 0, -cos(a)) * 30, 1); var h: Dictionary = G.player.get_world_3d().direct_space_state.intersect_ray(q); ahead = 30.0 if h.is_empty() else G.player.cam.global_position.distance_to(h.position)
	print("%.1fs " % (Time.get_ticks_msec() * .001), "ahead %.1fm " % ahead, "[look] %-26s turned=%s mode=%d paused=%s frozen=%s focus=%s" % [tag_, d, Input.mouse_mode, get_tree().paused, G.player.frozen if is_instance_valid(G.player) else "-", get_window().has_focus()])
func press_btn(t: String) -> void:
	for b in G.main.menus.root.find_children("*", "Button", true, false): if b.text.begins_with(t): b.pressed.emit(); return
	print("no button ", t)
func use(t: String) -> void:
	for i in G.level.find_children("*", "Interact", true, false): if i.prompt.contains(t): i.fire(); return
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; RenderingServer.render_loop_enabled = false; await w(1.5)
	if "short" in OS.get_cmdline_user_args():
		await probe("hub start"); G.main._open(); G.main.menus.pause(); print("A ", Time.get_ticks_msec()); await get_tree().process_frame; print("B ", Time.get_ticks_msec()); await w(.3); print("C ", Time.get_ticks_msec()); G.main.unpause(); await w(.2); await probe("after pause menu"); G.main.show_loadout(Callable()); await w(.4); G.main.find_children("*", "LoadoutUI", true, false)[0]._close(); await w(.2); await probe("after armoury"); G.level.hoist.lever.action.call()
		for i in 3: await w(1.0); await probe("deploy ride %d" % i)
		get_tree().quit(); return
	if "facing" in OS.get_cmdline_user_args():
		for q in [["hub", 0], ["tutorial", 0], ["tutorial", 1], ["tutorial", 2], ["mission1", 1], ["mission1", 2], ["mission1", 3], ["mission1", 4], ["mission1", 5]]: G.main.go(q[0], q[1]); await w(1.0); await probe("%s cp%d" % q)
		get_tree().quit(); return
	press_btn("TRAINING"); await w(.2); for i in 1: await probe("title>tutorial %d" % i); await w(.5)
	G.main.go("hub"); await w(1.5); await probe("hub"); use("lift"); for i in 5: await w(.35); await probe("lift>tutorial %d" % i)
	G.main.go("mission1"); await w(1.0)
	for i in 3: await probe("ride %d" % i); await w(1.0)
	for c in range(1, 6): G.main.go("mission1", c); await w(1.2); await probe("mission cp%d" % c)
	for c in [1, 2]: G.main.go("tutorial", c); await w(1.2); await probe("tutorial cp%d" % c)
	G.main.go("hub"); await w(1.2); G.level.hoist.lever.action.call(); for i in 4: await w(1.0); await probe("deploy ride %d" % i)
	G.main.go("mission1", 2); await w(1.0); G.main._open(); G.main.menus.pause(); await w(.3); G.main.unpause(); await w(.2); await probe("after pause menu")
	get_tree().quit()
