extends Node
## Owns the current level and the menu layer.
var where := ""
var lv: Node3D
var menus := Menus.new()
var paused_by_menu := false
var inspector: Inspector = null

func _ready() -> void:
	G.main = self; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(menus); menus.closed.connect(_menu_closed); G.apply_settings(); Net.failed.connect(_net_lost)
	var a := OS.get_cmdline_user_args(); var w := "title"; var c := 0
	for x in a:
		if x.begins_with("level="): w = x.substr(6)
		if x.begins_with("cp="): c = int(x.substr(3))
	go(w, c)
	if "coop" in a: add_child(load("res://tools/cooptest.gd").new())
	if "reach" in a: add_child(load("res://tools/reach.gd").new())
	if "mantletest" in a: add_child(load("res://tools/mantletest.gd").new())
	if "holes" in a: add_child(load("res://tools/holes.gd").new())
	if "rectest" in a: add_child(load("res://tools/rectest.gd").new())
	if "pushtest" in a: add_child(load("res://tools/pushtest.gd").new())
	if "dietest" in a: add_child(load("res://tools/dietest.gd").new())
	if "navcheck" in a: add_child(load("res://tools/navcheck.gd").new())
	if "menutest" in a: add_child(load("res://tools/menutest.gd").new())
	if "rooftest" in a: add_child(load("res://tools/rooftest.gd").new())
	if "hptest" in a: add_child(load("res://tools/hptest.gd").new())
	if "weptest" in a: add_child(load("res://tools/weptest.gd").new())
	if "inftest" in a: add_child(load("res://tools/inftest.gd").new())
	if "econtest" in a: add_child(load("res://tools/econtest.gd").new())
	if "instest" in a: add_child(load("res://tools/instest.gd").new())
	if "raytest" in a: add_child(load("res://tools/ray.gd").new())
	if "notetest" in a: add_child(load("res://tools/notetest.gd").new())
	if "bodytest" in a: add_child(load("res://tools/bodytest.gd").new())
	if "sleeptest" in a: add_child(load("res://tools/sleeptest.gd").new())
	if "batchtest" in a: add_child(load("res://tools/batchtest.gd").new())
	if "speedtest" in a: add_child(load("res://tools/speedtest.gd").new())
	if "holetest" in a: add_child(load("res://tools/holetest.gd").new())
	if "aitest" in a: add_child(load("res://tools/aitest.gd").new())
	if "vaulttest" in a: add_child(load("res://tools/vaulttest.gd").new())
	if "doortest" in a: add_child(load("res://tools/doortest.gd").new())
	if "probe" in a: add_child(load("res://tools/probe.gd").new())
	if "hike" in a: add_child(load("res://tools/hike.gd").new())
	if "clicktest" in a: add_child(load("res://tools/clicktest.gd").new())
	if "flood" in a: add_child(load("res://tools/walk.gd").new())
	if "looktest" in a: add_child(load("res://tools/looktest.gd").new())
	if "shots" in a: add_child(load("res://tools/shots.gd").new())
	if "shotsgl" in a: add_child(load("res://tools/shotsgl.gd").new())
	if "pr5" in a: add_child(load("res://tools/pr5.gd").new())
	if "rctest" in a: add_child(load("res://tools/rctest.gd").new())
	if "cooprc" in a: add_child(load("res://tools/cooprc.gd").new())
	if "mindtest" in a: add_child(load("res://tools/mindtest.gd").new())
	if "nstest" in a: add_child(load("res://tools/nstest.gd").new())
	if "drilltest" in a: add_child(load("res://tools/drilltest.gd").new())
	if "meleetest" in a: add_child(load("res://tools/meleetest.gd").new())
	if "coopns" in a: add_child(load("res://tools/coopns.gd").new())
	if "bot" in a: var b = load("res://tools/bot.gd").new(); add_child(b)

func go(w: String, cp := 0) -> void:
	get_tree().paused = false; menus.clear()
	if lv: lv.queue_free(); lv = null; G.level = null; G.player = null; await get_tree().process_frame; await get_tree().process_frame
	Snd.stop_all(.6); Snd.muffle(0); where = w; lv = {"title": TitleScene, "hub": Camp, "tutorial": Tutorial, "drill": Drill, "mission1": RollCall, "mission2": NarrowStreet, "mission3": Mission3, "mission4": Mission4}[w].new(); lv.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(lv); G.level = lv; lv.start(cp)
	if w == "title":
		menus.title()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else: Net.look(false); _grab()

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
	if inspector == null and e.is_action_pressed("pause") and where != "title" and not get_tree().paused and lv and not lv.over and menus.root.get_child_count() == 0: _open(); menus.pause()

func inspect() -> void: menus.clear(); inspector = Inspector.new(); add_child(inspector); inspector.open("mission1")
func _input(e: InputEvent) -> void: ## F8 while playing alone: step out and look around
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F8 and inspector == null and not Net.on and where not in ["", "title"] and is_instance_valid(G.player) and not get_tree().paused and not lv.over and not G.player.down:
		get_viewport().set_input_as_handled(); inspector = Inspector.new(); add_child(inspector); inspector.step_out()

func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT and inspector == null and OS.get_cmdline_user_args().is_empty() and not Net.on and where not in ["", "title"] and lv and not get_tree().paused and not lv.over: _open(); menus.pause()
	if n == NOTIFICATION_WM_CLOSE_REQUEST: G.save()

func show_doc(h: String, b: String) -> void: _open(); menus.document(h, b)
func show_brief(cb: Callable, only := -1) -> void: _open(); menus.briefing(cb, -1, only)
func show_dead(why: String) -> void: _open(); menus.dead(why)
func show_debrief(h: String, b: String, s: Dictionary) -> void: b += Salvage.bank(G.player); _open(); menus.debrief(h, b, s, func(): go("hub"))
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

func show_desk(u: CanvasLayer, cb: Callable) -> void: ## Okafor's counter, the fitting station
	_open(); add_child(u); u.closed.connect(func(): _menu_closed(); if cb.is_valid(): cb.call())
