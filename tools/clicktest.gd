extends Node
# dev-only: real left clicks through every menu and interaction must never fire the gun
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
var P: Player
func mouse(on: bool, p := Vector2(1250, 700)) -> void: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = on; e.position = get_viewport().get_final_transform() * p; e.global_position = e.position; Input.parse_input_event(e)
func shots() -> int: return P.stats.shots
func ok(c: bool, m: String) -> void: print("ok   " if c else "BAD  ", m, "   shots ", shots(), " pressed ", Input.is_action_pressed("fire"), " ok ", P.trig_ok)
func act(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_window().size = Vector2i(1280, 720); await w(1.8); P = G.player; P.god = true; P.riding = false; P.frozen = false; P.disarm(false); await w(.6)
	mouse(true); await w(.15); mouse(false); await w(.2); ok(shots() > 0, "a normal click fires (%d)" % shots()); var n := shots()
	G.main._open(); G.main.menus.pause(); await w(.3); mouse(true); await w(.1); mouse(false); await w(.1); ok(shots() == n, "clicks while paused")
	var b: Button = null
	for q in G.main.menus.root.find_children("*", "Button", true, false): if q.text == "RESUME": b = q
	mouse(true, b.get_global_rect().get_center()); await w(.1); mouse(false, b.get_global_rect().get_center()); await w(.5); ok(shots() == n and not get_tree().paused, "clicking RESUME")
	G.main._open(); G.main.menus.pause(); await w(.2); mouse(true); await w(.1); G.main.unpause(); await w(.5); ok(shots() == n, "button still held when the game resumes"); mouse(false); await w(.3); mouse(true); await w(.15); mouse(false); await w(.1); ok(shots() > n, "next fresh click fires"); n = shots(); await w(.3)
	G.main.show_doc("Note", "text"); await w(.2); mouse(true, Vector2(5, 5)); await w(.1); G.main.menus.shut(); await w(.4); ok(shots() == n, "closing a document"); mouse(false); await w(.3)
	var i := Interact.make(G.level, P.cam.global_position - P.cam.global_basis.z * 1.2, Vector3(.6, .6, .6), "Test", func(): pass, 1.2); await w(.2); act("use", true); await w(.05); for k in 5: mouse(true); await w(.1); mouse(false); await w(.1)
	ok(shots() == n and P.focus == i, "clicking during a hold interaction"); mouse(true); await w(.7); act("use", false); await w(.4); ok(shots() == n, "still held after it finishes"); mouse(false); i.queue_free(); await w(.3); mouse(true); await w(.15); mouse(false); await w(.1); ok(shots() > n, "and firing works again"); print("DONE"); get_tree().quit()
