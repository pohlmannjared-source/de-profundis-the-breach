extends Node
# dev-only: real mouse clicks and Esc through the front menu
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func R() -> Control: return G.main.menus.root
func names() -> Array: return R().find_children("*", "Button", true, false).map(func(b): return b.text)
func click(t: String) -> void:
	for b in R().find_children("*", "Button", true, false):
		if b.text == t:
			var p: Vector2 = get_viewport().get_final_transform() * b.get_global_rect().get_center()
			for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; Input.parse_input_event(e); await w(.06)
			await w(.2); print(t, " -> ", G.main.where, " ", names()); return
	print("BAD no button ", t)
func esc() -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.pressed = d; Input.parse_input_event(e); await w(.06)
	await w(.2); print("ESC -> ", names())
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.0); print(names())
	if "pics" in OS.get_cmdline_user_args():
		for t in ["", "PLAY", "MULTIPLAYER"]:
			if t != "": await click(t)
			RenderingServer.force_draw(false); await get_tree().process_frame; get_viewport().get_texture().get_image().save_jpg("/tmp/menu_%s.jpg" % t, .9)
		get_tree().quit(); return
	for t in ["PLAY", "MULTIPLAYER", "BACK"]: await click(t)
	await esc(); await esc()
	for t in ["SETTINGS", "BACK", "PLAY", "SOLO"]: await click(t)
	get_tree().quit()
