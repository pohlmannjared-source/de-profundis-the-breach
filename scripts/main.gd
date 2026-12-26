extends Node
## Owns the current level and the menu layer.
var where := ""
var lv: Node3D
var menus := Menus.new()
var paused_by_menu := false

func _ready() -> void:
	G.main = self; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(menus); menus.closed.connect(_menu_closed); G.apply_settings(); Net.failed.connect(_net_lost)
	var a := OS.get_cmdline_user_args(); var w := "title"; var c := 0
	for x in a:
		if x.begins_with("level="): w = x.substr(6)
		if x.begins_with("cp="): c = int(x.substr(3))
	go(w, c)

func go(w: String, cp := 0) -> void:
	get_tree().paused = false; menus.clear()
	if lv: lv.queue_free(); lv = null; G.level = null; G.player = null; await get_tree().process_frame; await get_tree().process_frame
	Snd.stop_all(.6); Snd.muffle(0); where = w; lv = {"title": TitleScene, "hub": Hub, "tutorial": Tutorial, "mission1": Mission, "mission2": Mission2, "mission3": Mission3}[w].new(); lv.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(lv); G.level = lv; lv.start(cp)
	if w == "title":
		if Net.on: menus.coop()
		else: menus.title()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else: _grab()

func _grab() -> void: if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _net_lost(why: String) -> void: ## back to the title with the reason, wherever we were
	if where != "title": await go("title")
	menus.clear(); menus.coop(why)

func _open() -> void: ## with other people in the game the world cannot stop; the menu just takes the controls
	if Net.on:
		if is_instance_valid(G.player): G.player.ui = true
	else: get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _menu_closed() -> void:
	if where == "title": return
	get_tree().paused = false; if is_instance_valid(G.player): G.player.ui = false
	_grab()
func unpause() -> void: menus.clear(); _menu_closed()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and where != "title" and not get_tree().paused and lv and not lv.over and menus.root.get_child_count() == 0: _open(); menus.pause()

func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.get_cmdline_user_args().is_empty() and not Net.on and where not in ["", "title"] and lv and not get_tree().paused and not lv.over: _open(); menus.pause()
	if n == NOTIFICATION_WM_CLOSE_REQUEST: G.save()

func show_doc(h: String, b: String) -> void: _open(); menus.document(h, b)
func show_brief(cb: Callable) -> void: _open(); menus.briefing(cb)
func show_dead(why: String) -> void: _open(); menus.dead(why)
func show_debrief(h: String, b: String, s: Dictionary) -> void: _open(); menus.debrief(h, b, s, func(): go("hub") if not Net.on else go("title"))
func show_choice(h: String, b: String, a: String, ca: Callable, c: String, cc: Callable) -> void: _open(); menus.choice(h, b, a, ca, c, cc)
func show_operator(cb: Callable) -> void:
	if where != "title": _open()
	menus.visible = false; var u := OperatorUI.new(); add_child(u); u.closed.connect(_operator_done.bind(cb))

func _operator_done(cb: Callable) -> void:
	menus.visible = true
	if where != "title": _menu_closed()
	if cb.is_valid(): cb.call()

func show_loadout(cb: Callable) -> void:
	if where == "title": menus.visible = false; var w := LoadoutUI.new(); add_child(w); w.closed.connect(func(): menus.visible = true; if cb.is_valid(): cb.call()); return
	_open(); var u := LoadoutUI.new(); add_child(u); u.closed.connect(func(): _menu_closed(); if is_instance_valid(G.player): G.player.equip(G.loadout); G.player.disarm(where == "hub"); if cb.is_valid(): cb.call())
