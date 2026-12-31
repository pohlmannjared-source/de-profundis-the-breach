class_name Menus
extends CanvasLayer
## Title, pause, settings, briefing, document and end screens.

var root := Control.new()
signal closed

func _ready() -> void:
	layer = 30; process_mode = Node.PROCESS_MODE_ALWAYS; root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root) # must not swallow mouse movement during play

func clear() -> void:
	for c in root.get_children(): root.remove_child(c); c.queue_free()

func shut() -> void: clear(); closed.emit()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and root.get_child_count() > 0 and has_meta("esc"): get_viewport().set_input_as_handled(); (get_meta("esc") as Callable).call()

func dim(a := .6) -> void: var c := ColorRect.new(); c.color = Color(0, 0, 0, a); c.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(c)

func column(x: float, y: float, w: float) -> VBoxContainer:
	var v := VBoxContainer.new(); v.position = Vector2(x, y); v.custom_minimum_size.x = w; v.add_theme_constant_override("separation", 10); root.add_child(v); return v

func panel(w: float, h: float) -> VBoxContainer:
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(c); var p := PanelContainer.new(); p.custom_minimum_size = Vector2(w, h); c.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v); return v

## The front pages share the logo; only the buttons under it change.
func title() -> void:
	_front([["PLAY", play], ["OPERATOR", func(): G.main.show_operator(Callable())], ["SETTINGS", func(): options(title)], ["MAP INSPECTOR", func(): G.main.inspect()], ["QUIT", func(): G.save(); get_tree().quit()]], func(): pass)
func play() -> void:
	_front([["SOLO", func(): G.main.go("hub")], ["MULTIPLAYER", func(): coop()], ["BACK", title]], title)
func _front(items: Array, back: Callable) -> void:
	clear(); remove_meta("coop") if has_meta("coop") else null; set_meta("esc", back); var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0, 0, 0, .88)); gr.set_color(1, Color(0, 0, 0, 0)); gt.gradient = gr; g.texture = gt; g.set_anchors_preset(Control.PRESET_LEFT_WIDE); g.offset_right = 900; g.stretch_mode = TextureRect.STRETCH_SCALE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(g)
	var v := column(110, 190, 380); UI.label(v, "DE PROFUNDIS", 104, Color(.93, .93, .89), true).add_theme_constant_override("line_spacing", -20); UI.label(v, "THE BREACH", 38, UI.LINE, true); UI.label(v, "Ninety metres down, something is pulling.", 23, Color(UI.TXT, .65)); var s := Control.new(); s.custom_minimum_size.y = 50; v.add_child(s)
	var bx := VBoxContainer.new(); bx.custom_minimum_size.x = 340; bx.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; bx.add_theme_constant_override("separation", 9); v.add_child(bx)
	for i in items.size(): var bt := UI.button(bx, items[i][0], items[i][1], 340); if i == 0: bt.grab_focus()
	var l := UI.label(root, "BUILD   0.12     HEADPHONES RECOMMENDED", 18, Color(UI.TXT, .5)); l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); l.position = Vector2(112, -60) + Vector2(0, l.get_viewport_rect().size.y)

# ------------------------------------------------------------------ co-op
func coop(why := "") -> void:
	clear(); set_meta("coop", 1); set_meta("esc", func(): Net.look(false); Net.leave(); play()); if not Net.changed.is_connected(_lobby_again): Net.changed.connect(_lobby_again); Net.found_changed.connect(_lobby_again)
	Net.look(true); dim(.55); var v := panel(980, 560); UI.label(v, "MULTIPLAYER", 58, UI.LINE, true)
	if why != "": UI.label(v, why, 24, Color(1, .45, .35))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 56); v.add_child(h); var a := VBoxContainer.new(); a.custom_minimum_size.x = 420; a.add_theme_constant_override("separation", 10); h.add_child(a); var b := VBoxContainer.new(); b.custom_minimum_size.x = 440; b.add_theme_constant_override("separation", 10); h.add_child(b)
	UI.label(a, "JOIN A GAME", 26, Color.WHITE, true); UI.label(a, "Type the address the host gives you.\nOver Hamachi it starts with 25.", 20, Color(UI.TXT, .7)); var le := LineEdit.new(); le.placeholder_text = "25.12.34.56"; le.text = Net.last_ip; le.add_theme_font_size_override("font_size", 28); a.add_child(le)
	var go := func(_t = ""): var e := Net.join(le.text); if e != "": coop(e) else: _joining(le.text)
	le.text_submitted.connect(go); UI.button(a, "JOIN", go, 200); UI.label(a, "GAMES FOUND NEARBY", 20, Color(UI.TXT, .6), true)
	if Net.found.is_empty(): UI.label(a, "None yet. This list is a convenience:\ntyping the address always works.", 19, Color(UI.TXT, .5))
	for ip in Net.found: var f: Dictionary = Net.found[ip]; UI.button(a, "%s    %d of 4    %s" % [f.name, f.n, ip], func(): var e := Net.join(ip); if e != "": coop(e) else: _joining(ip), 400)
	UI.label(b, "HOST A GAME", 26, Color.WHITE, true); UI.label(b, "You go to the army camp. Up to three friends\njoin you there, and you choose the mission.\nIf Windows asks, allow the game on public AND private\nnetworks: Windows treats Hamachi as public.", 20, Color(UI.TXT, .7)); UI.button(b, "HOST", func():
		var e := Net.host_game()
		if e != "": coop(e)
		else: Net.look(false); G.main.go("hub")
	, 200)
	UI.button(v, "BACK", func(): Net.look(false); play(), 160)

func _joining(ip: String) -> void:
	clear(); set_meta("esc", func(): Net.leave(); coop()); dim(.55); var v := panel(700, 260); UI.label(v, "CONNECTING", 48, UI.LINE, true); UI.label(v, "Calling %s ..." % ip, 25); UI.button(v, "CANCEL", func(): Net.leave(); coop(), 180)

func _lobby_again() -> void:
	if G.main.where != "title" or root.get_child_count() == 0 or not visible: return
	if get_viewport().gui_get_focus_owner() is LineEdit and not Net.on: return # do not wipe an address being typed
	if not Net.on and has_meta("coop"): coop()

func pause() -> void:
	if Net.on:
		clear(); dim(.55); set_meta("esc", func(): G.main.unpause()); var c := column(110, 200, 420); UI.label(c, "STILL LIVE", 64, Color(.93, .93, .89), true); UI.label(c, "The world does not stop in co-op.", 22, Color(UI.TXT, .7)); UI.button(c, "RESUME", func(): G.main.unpause()).grab_focus(); UI.button(c, "CONTROLS", func(): controls(pause)); UI.button(c, "SETTINGS", func(): options(pause))
		if Net.host and G.main.where != "hub": UI.button(c, "RESTART SQUAD FROM CHECKPOINT", func(): G.main.unpause(); G.level.retry()); UI.button(c, "TAKE THE SQUAD BACK TO CAMP", func(): G.main.unpause(); Net.begin("hub", 0))
		elif Net.host:
			UI.label(c, "FRIENDS JOIN AT", 22, UI.LINE, true)
			for ad in Net.addresses(): UI.button(c, "%s    %s    COPY" % [ad[0], ad[1]], func(): DisplayServer.clipboard_set(ad[0]); G.player.hud.toast("COPIED"))
			UI.label(c, "Hamachi: the one that starts with 25.\nBlocked? Allow UDP port %d in your firewall." % Net.PORT, 19, Color(UI.TXT, .6))
		UI.button(c, "LEAVE SQUAD", func(): Net.leave(); G.main.unpause(); G.main.go("title")); return
	clear(); dim(.72); set_meta("esc", func(): G.main.unpause()); var v := column(110, 200, 360); UI.label(v, "HOLDING", 64, Color(.93, .93, .89), true); UI.button(v, "RESUME", func(): G.main.unpause()).grab_focus()
	UI.button(v, "CONTROLS", func(): controls(pause)); UI.button(v, "SETTINGS", func(): options(pause))
	if G.main.where != "hub": UI.button(v, "RESTART FROM CHECKPOINT", func(): G.main.unpause(); G.level.retry()); UI.button(v, "ABORT TO CAMP", func(): G.main.unpause(); G.main.go("hub"))
	UI.button(v, "QUIT TO TITLE", func(): G.save(); G.main.unpause(); G.main.go("title"))

func controls(back: Callable) -> void:
	clear(); dim(.85); set_meta("esc", back); var v := panel(860, 500); UI.label(v, "CONTROLS", 40, UI.LINE, true); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 34); g.add_theme_constant_override("v_separation", 7); v.add_child(g)
	for r in [["W A S D", "Move  (up and down on a rope)"], ["SHIFT", "Sprint"], ["CTRL / C", "Crouch, hold / toggle"], ["Q  E", "Lean"], ["F", "Interact, hold for some actions"], ["LMB  RMB", "Fire / aim, or raise shield"], ["R", "Reload"], ["V", "Melee or shield bash"], ["1  2  3", "Primary / sidearm / pick"], ["4  5", "Frag / lay shock mine"], ["T", "Torch"], ["N", "Night vision"], ["B", "Rebreather"], ["H", "Trauma kit"], ["J", "Swap battery"], ["G", "Throw noisemaker"], ["X", "Throw flare"], ["Z", "Drop chem-light"], ["K", "Leave the cheapest salvage"], ["F8", "Map inspector, solo only"], ["SPACE", "Jump"]]: UI.label(g, r[0], 22, UI.LINE, true); UI.label(g, r[1], 22)
	UI.button(v, "BACK", back).grab_focus()

func _slider(v: Node, n: String, k: String, a: float, b: float, st: float, fmt := "%.2f") -> void:
	var h := HBoxContainer.new(); v.add_child(h); var l := UI.label(h, n, 22); l.custom_minimum_size.x = 230; var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = st; s.value = G.settings[k]; s.custom_minimum_size.x = 330; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(s); var q := UI.label(h, fmt % float(G.settings[k]), 22, UI.LINE); q.custom_minimum_size.x = 70
	s.value_changed.connect(func(x): G.settings[k] = x; q.text = fmt % x; G.apply_settings())

func _toggle(v: Node, n: String, k: String) -> void:
	var b := CheckButton.new(); b.text = n; b.button_pressed = G.settings[k]; b.toggled.connect(func(x): G.settings[k] = x; G.apply_settings()); v.add_child(b)

func options(back: Callable) -> void:
	clear(); dim(.85); var bk := func(): G.save(); back.call()
	set_meta("esc", bk); var v := panel(760, 560); UI.label(v, "SETTINGS", 40, UI.LINE, true); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); UI.label(h, "Graphics", 22).custom_minimum_size.x = 230
	var bs: Array[Button] = []
	for i in 4: var b := UI.button(h, ["LOW", "MEDIUM", "HIGH", "ULTRA"][i], func(): G.settings.gfx = i; G.apply_settings(); (func(): for j in 4: bs[j].button_pressed = j == i).call()); b.toggle_mode = true; b.button_pressed = G.settings.gfx == i; bs.append(b)
	_slider(v, "Render scale", "scale", .5, 1.0, .05); _slider(v, "Brightness", "bright", .6, 1.8, .05); _slider(v, "Field of view", "fov", 65, 100, 1, "%.0f"); _slider(v, "Mouse sensitivity", "sens", .2, 3.0, .05); _slider(v, "Master volume", "master", 0, 1, .05); _slider(v, "Effects volume", "sfx", 0, 1, .05); _slider(v, "Music volume", "music", 0, 1, .05)
	var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 26); v.add_child(g); _toggle(g, "Fullscreen", "fullscreen"); _toggle(g, "V-sync", "vsync"); _toggle(g, "Invert Y", "invert"); _toggle(g, "Subtitles", "subs"); UI.button(v, "BACK", bk).grab_focus()

func document(head: String, body: String) -> void:
	clear(); dim(.55); set_meta("esc", shut); var v := panel(720, 300); UI.label(v, head.to_upper(), 32, UI.LINE, true); var r := UI.rich(v, body, 24); r.custom_minimum_size.x = 660; UI.button(v, "CLOSE", shut).grab_focus(); Snd.play("pickup", -10, .8)

## Pass a mission to `only` to read that one without choosing: what the host's squad sees.
func briefing(accept: Callable, sel := -1, only := -1) -> void:
	clear(); dim(.75); set_meta("esc", shut); var v := panel(1080, 640); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 40); v.add_child(h); var l := VBoxContainer.new(); l.custom_minimum_size.x = 610; l.add_theme_constant_override("separation", 10); h.add_child(l); var sec := ShaftMap.new(); sec.custom_minimum_size = Vector2(380, 560); h.add_child(sec)
	if sel == G.DRILL and only < 0: sec.level = 0; sec.picked.connect(func(k): briefing(accept, k)); _drill_page(l, v); return
	var i: int = clampi(only if only >= 0 else sel if sel >= 0 else int(G.progress.sel) if G.progress.accepted else G.next(), 0, G.MISSIONS.size() - 1); var q: Dictionary = G.MISSIONS[i]; sec.level = q.level; sec.choose = only < 0; sec.picked.connect(func(k): briefing(accept, k))
	UI.label(l, "MISSION %d      LEVEL %d%s" % [i + 1, q.level, "      COMPLETED" if G.progress[q.id] else ""], 24, Color(UI.TXT, .6), true)
	UI.label(l, q.title, 60, UI.LINE, true); UI.rich(l, q.text, 24); var ob := ""
	for k in q.tasks.size(): ob += "\n%d.  %s" % [k + 1, q.tasks[k]]
	UI.rich(l, "[color=#ffb84d]OBJECTIVES[/color]" + ob, 23); UI.rich(l, "[color=#ff6a4d]HAZARDS[/color]\n" + q.haz, 23); UI.rich(l, "[color=#9fd8a0]PAY[/color]   $%d on return. The quartermaster takes it back off you." % (750 if q.id == "mission2" else 600), 23)
	_difficulty(l, only < 0 and not Net.client(), 610)
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 12); v.add_child(b); if only >= 0: UI.button(b, "CLOSE", shut, 200).grab_focus(); return
	UI.button(b, "ACCEPT MISSION" if not G.progress.accepted or G.progress.sel != i else "UNDERSTOOD", func(): G.progress.sel = i; shut(); accept.call(), 230).grab_focus(); UI.button(b, "NOT YET", shut, 150)

func _drill_page(l: Control, v: Control) -> void:
	UI.label(l, "SURFACE CAMP      11 MINUTES%s" % ("      COMPLETED" if G.progress.drill else ""), 24, Color(UI.TXT, .6), true)
	UI.label(l, "BASIC TRAINING", 60, UI.LINE, true); UI.rich(l, "Before this you were a prisoner, not a soldier. The army's answer is one short drill in the camp yard.\n\n[b]Learn to move, shoot and patch yourself up.[/b] The course assumes the enemy is a man.", 24)
	UI.rich(l, "[color=#ffb84d]DRILL[/color]\n1.  Move, crouch and climb\n2.  Torch, carbine and reload\n3.  Wrench and noisemaker\n4.  First aid", 23)
	UI.rich(l, "[color=#ff6a4d]HAZARDS[/color]\nNone listed.", 23)
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 12); v.add_child(b)
	var go_ := UI.button(b, "START TRAINING", func(): shut(); G.main.go("drill"), 230); UI.button(b, "NOT YET", shut, 150)
	if Net.on: go_.disabled = true; UI.label(b, "Solo only. Leave the squad to train.", 20, Color(UI.TXT, .6))
	else: go_.grab_focus()

## Four buttons and a line saying what the chosen one means. Whoever cannot choose just reads it.
func _difficulty(l: Control, can: bool, wide: int) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); l.add_child(h); UI.label(h, "DIFFICULTY", 22, UI.LINE, true).custom_minimum_size.x = 112; var bs := []
	var t := UI.rich(l, "", 20); t.custom_minimum_size = Vector2(wide, 52)
	var show_ := func(): t.text = G.DIFF[G.diff_n()].text; for j in bs.size(): bs[j].modulate = Color.WHITE if j == G.diff_n() else Color(1, 1, 1, .42)
	if not can: UI.label(h, G.DIFF[G.diff_n()].name, 24, Color.WHITE, true); t.text = G.DIFF[G.diff_n()].text; return
	for i in G.DIFF.size():
		bs.append(UI.button(h, G.DIFF[i].name, func(): G.progress.diff = i; G.save(); show_.call(); if G.level is Hub: G.level.welcome(), 116))
	show_.call()

func choice(head: String, body: String, a: String, ca: Callable, b_: String, cb: Callable) -> void:
	clear(); dim(.6); set_meta("esc", func(): pass); var v := panel(820, 320); UI.label(v, head, 46, UI.LINE, true); var r := UI.rich(v, body, 25); r.custom_minimum_size.x = 760; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); UI.button(h, a, func(): shut(); ca.call(), 340); UI.button(h, b_, func(): shut(); cb.call(), 340)

func dead(why: String) -> void:
	clear(); dim(.0); set_meta("esc", func(): pass); var v := column(110, 300, 420); UI.label(v, "SIGNAL LOST", 84, Color(.8, .12, .08), true); UI.label(v, why, 25, Color(UI.TXT, .75)); if Net.client(): UI.label(v, "%s can restart from the checkpoint." % Net.roster.get(1, {}).get("name", "The host"), 25, UI.LINE); UI.button(v, "LEAVE SQUAD", func(): Net.leave(); G.main.go("title")); return
	UI.button(v, "TRY AGAIN FROM CHECKPOINT", func(): shut(); G.level.retry()).grab_focus(); if Net.on: UI.button(v, "BACK TO CAMP", func(): shut(); Net.begin("hub", 0)); return
	UI.button(v, "RETURN TO CAMP", func(): shut(); G.main.go("hub"))

func debrief(head: String, body: String, s: Dictionary, next: Callable) -> void:
	clear(); dim(.88); set_meta("esc", func(): pass); var v := panel(860, 480); UI.label(v, head, 58, UI.LINE, true); var r := UI.rich(v, body, 25); r.custom_minimum_size.x = 800; var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 8); v.add_child(g); var acc := 0 if s.shots == 0 else int(100.0 * s.hits / s.shots)
	for q in [["Time below", "%d:%02d" % [int(s.time) / 60, int(s.time) % 60]], ["Creatures killed", str(s.kills)], ["Shots fired", str(s.shots)], ["Accuracy", "%d%%" % acc], ["Damage taken", str(int(s.dmg))], ["Rating", _rate(s)], ["Difficulty", G.DIFF[G.diff_n()].name]]: UI.label(g, q[0], 23, Color(UI.TXT, .65)); UI.label(g, q[1], 27, Color.WHITE, true)
	UI.button(v, "RETURN TO CAMP", func(): shut(); next.call(), 300).grab_focus()

func _rate(s: Dictionary) -> String: return "GHOST" if s.kills == 0 else "CLEAN" if s.dmg < 40 else "SCARRED" if s.dmg < 160 else "BARELY"
