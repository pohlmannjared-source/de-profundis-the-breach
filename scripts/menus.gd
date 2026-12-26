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

func title() -> void:
	clear(); remove_meta("coop") if has_meta("coop") else null; set_meta("esc", func(): pass); var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0, 0, 0, .88)); gr.set_color(1, Color(0, 0, 0, 0)); gt.gradient = gr; g.texture = gt; g.set_anchors_preset(Control.PRESET_LEFT_WIDE); g.offset_right = 900; g.stretch_mode = TextureRect.STRETCH_SCALE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(g)
	var v := column(110, 190, 380); UI.label(v, "DE PROFUNDIS", 104, Color(.93, .93, .89), true).add_theme_constant_override("line_spacing", -20); UI.label(v, "THE BREACH", 38, UI.LINE, true); UI.label(v, "The farther down you go, the more the radio screams.", 23, Color(UI.TXT, .65)); var s := Control.new(); s.custom_minimum_size.y = 50; v.add_child(s)
	var bx := VBoxContainer.new(); bx.custom_minimum_size.x = 340; bx.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; bx.add_theme_constant_override("separation", 9); v.add_child(bx)
	var first := UI.button(bx, "CONTINUE" if G.progress.intro else "REPORT FOR DUTY", func(): G.main.go("hub"), 340); UI.button(bx, "TRAINING", func(): G.main.go("tutorial"), 340)
	UI.button(bx, "MISSIONS", func(): missions(), 340)
	UI.button(bx, "CO-OP  (2 TO 4 PLAYERS)", func(): coop(), 340)
	UI.button(bx, "OPERATOR", func(): G.main.show_operator(Callable()), 340)
	UI.button(bx, "SETTINGS", func(): options(title), 340); UI.button(bx, "QUIT", func(): G.save(); get_tree().quit(), 340); first.grab_focus()
	var l := UI.label(root, "DEMO   0.6     HEADPHONES RECOMMENDED", 18, Color(UI.TXT, .5)); l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); l.position = Vector2(112, -60) + Vector2(0, l.get_viewport_rect().size.y)

## Straight to a mission, or back to one already played. Everything is open here; the story order is kept in the hub.
func missions() -> void:
	clear(); dim(.6); set_meta("esc", title); var v := panel(900, 520); UI.label(v, "MISSIONS", 58, UI.LINE, true)
	for i in G.MISSIONS.size():
		var q: Dictionary = G.MISSIONS[i]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); v.add_child(h); var b := UI.button(h, "%d   %s" % [i + 1, q.title], func(): Deep.carry = {}; G.main.go(q.id), 340); if i == G.next(): b.grab_focus()
		var t := UI.label(h, "Level %d%s" % [q.level, "     completed" if G.progress[q.id] else ""], 24, Color(UI.TXT, .75)); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UI.label(v, "You go in with the loadout from the armoury.", 21, Color(UI.TXT, .6)); var f := HBoxContainer.new(); f.add_theme_constant_override("separation", 12); v.add_child(f); UI.button(f, "LOADOUT", func(): G.main.show_loadout(missions), 200); UI.button(f, "BACK", title, 160)

# ------------------------------------------------------------------ co-op
var ready_ := false
var pick_ := -1            ## the mission the host has chosen
func coop(why := "") -> void:
	clear(); set_meta("coop", 1); set_meta("esc", func(): Net.look(false); Net.leave(); title()); if not Net.changed.is_connected(_lobby_again): Net.changed.connect(_lobby_again); Net.found_changed.connect(_lobby_again)
	if Net.on and not Net.roster.is_empty(): Net.look(false); _lobby(); return
	Net.look(true); ready_ = false; dim(.55); var v := panel(980, 560); UI.label(v, "CO-OP", 58, UI.LINE, true)
	if why != "": UI.label(v, why, 24, Color(1, .45, .35))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 56); v.add_child(h); var a := VBoxContainer.new(); a.custom_minimum_size.x = 420; a.add_theme_constant_override("separation", 10); h.add_child(a); var b := VBoxContainer.new(); b.custom_minimum_size.x = 440; b.add_theme_constant_override("separation", 10); h.add_child(b)
	UI.label(a, "JOIN A GAME", 26, Color.WHITE, true); UI.label(a, "Type the address the host gives you.\nOver Hamachi it starts with 25.", 20, Color(UI.TXT, .7)); var le := LineEdit.new(); le.placeholder_text = "25.12.34.56"; le.text = Net.last_ip; le.add_theme_font_size_override("font_size", 28); a.add_child(le)
	var go := func(_t = ""): var e := Net.join(le.text); if e != "": coop(e) else: _joining(le.text)
	le.text_submitted.connect(go); UI.button(a, "JOIN", go, 200); UI.label(a, "GAMES FOUND NEARBY", 20, Color(UI.TXT, .6), true)
	if Net.found.is_empty(): UI.label(a, "None yet. This list is a convenience:\ntyping the address always works.", 19, Color(UI.TXT, .5))
	for ip in Net.found: var f: Dictionary = Net.found[ip]; UI.button(a, "%s    %d of 4    %s" % [f.name, f.n, ip], func(): var e := Net.join(ip); if e != "": coop(e) else: _joining(ip), 400)
	UI.label(b, "HOST A GAME", 26, Color.WHITE, true); UI.label(b, "You run the mission. Up to three friends join you.\nIf Windows asks, allow the game on public AND private\nnetworks: Windows treats Hamachi as public.", 20, Color(UI.TXT, .7)); UI.button(b, "HOST", func(): var e := Net.host_game(); coop(e), 200)
	UI.button(v, "BACK", func(): Net.look(false); title(), 160)

func _joining(ip: String) -> void:
	clear(); set_meta("esc", func(): Net.leave(); coop()); dim(.55); var v := panel(700, 260); UI.label(v, "CONNECTING", 48, UI.LINE, true); UI.label(v, "Calling %s ..." % ip, 25); UI.button(v, "CANCEL", func(): Net.leave(); coop(), 180)

func _lobby_again() -> void:
	if G.main.where != "title" or root.get_child_count() == 0 or not visible: return
	if get_viewport().gui_get_focus_owner() is LineEdit and not Net.on: return # do not wipe an address being typed
	if Net.on and Net.roster.is_empty(): return
	if Net.on or has_meta("coop"): coop()

func _lobby() -> void:
	dim(.55); var v := panel(1080, 600); UI.label(v, "SQUAD", 58, UI.LINE, true); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 50); v.add_child(h); var a := VBoxContainer.new(); a.custom_minimum_size.x = 540; a.add_theme_constant_override("separation", 8); h.add_child(a); var b := VBoxContainer.new(); b.custom_minimum_size.x = 420; b.add_theme_constant_override("separation", 10); h.add_child(b)
	for id in Net.roster:
		var r: Dictionary = Net.roster[id]; var ap := Appearance.decode(r.app); var q := HBoxContainer.new(); q.add_theme_constant_override("separation", 14); a.add_child(q); var sw := ColorRect.new(); sw.color = Appearance.accent_colour(ap); sw.custom_minimum_size = Vector2(12, 52); q.add_child(sw)
		var n := UI.label(q, "%s  %02d" % [r.name, ap.number], 32, Color.WHITE, true); n.custom_minimum_size.x = 210; var w := UI.label(q, G.WEAPONS[r.load.primary].name, 21, Color(UI.TXT, .7)); w.custom_minimum_size.x = 160; UI.label(q, "HOST" if id == 1 else "READY" if r.ready else "getting ready", 21, UI.LINE if id == 1 or r.ready else Color(UI.TXT, .5), true)
	for i in Net.MAX - Net.roster.size(): UI.label(a, "    open slot", 24, Color(UI.TXT, .3))
	if Net.host:
		UI.label(b, "GIVE YOUR FRIENDS ONE OF THESE", 22, UI.LINE, true)
		for ad in Net.addresses(): UI.button(b, "%s    %s    COPY" % [ad[0], ad[1]], func(): DisplayServer.clipboard_set(ad[0]), 400)
		UI.label(b, "Hamachi: use the one that starts with 25.\nBlocked? Allow UDP port %d in your firewall." % Net.PORT, 19, Color(UI.TXT, .6))
	else: UI.label(b, "Connected to %s" % Net.last_ip, 22, UI.LINE, true); UI.label(b, "The host starts the mission.", 21, Color(UI.TXT, .7))
	UI.button(b, "OPERATOR", func(): G.main.show_operator(func(): Net.update_card(ready_)), 250); UI.button(b, "LOADOUT", func(): G.main.show_loadout(func(): Net.update_card(ready_)), 250)
	var f := HBoxContainer.new(); f.add_theme_constant_override("separation", 12); v.add_child(f)
	if Net.host:
		var waiting := Net.roster.keys().filter(func(i): return i != 1 and not Net.roster[i].ready).size()
		if pick_ < 0: pick_ = G.next()
		UI.button(f, "START" if waiting == 0 else "START ANYWAY  (%d not ready)" % waiting, func(): Deep.carry = {}; Net.begin(G.MISSIONS[pick_].id, 0), 220)
		UI.button(f, "MISSION %d:  %s   >" % [pick_ + 1, G.MISSIONS[pick_].title], func(): pick_ = (pick_ + 1) % G.MISSIONS.size(); coop(), 360)
	else: UI.button(f, "NOT READY" if ready_ else "READY", func(): ready_ = not ready_; Net.update_card(ready_), 220)
	UI.button(f, "LEAVE", func(): Net.leave(); title(), 160)

func pause() -> void:
	if Net.on:
		clear(); dim(.55); set_meta("esc", func(): G.main.unpause()); var c := column(110, 200, 420); UI.label(c, "STILL LIVE", 64, Color(.93, .93, .89), true); UI.label(c, "The world does not stop in co-op.", 22, Color(UI.TXT, .7)); UI.button(c, "RESUME", func(): G.main.unpause()).grab_focus(); UI.button(c, "CONTROLS", func(): controls(pause)); UI.button(c, "SETTINGS", func(): options(pause))
		if Net.host: UI.button(c, "RESTART SQUAD FROM CHECKPOINT", func(): G.main.unpause(); G.level.retry())
		UI.button(c, "LEAVE SQUAD", func(): Net.leave(); G.main.unpause(); G.main.go("title")); return
	clear(); dim(.72); set_meta("esc", func(): G.main.unpause()); var v := column(110, 200, 360); UI.label(v, "HOLDING", 64, Color(.93, .93, .89), true); UI.button(v, "RESUME", func(): G.main.unpause()).grab_focus()
	UI.button(v, "CONTROLS", func(): controls(pause)); UI.button(v, "SETTINGS", func(): options(pause))
	if G.main.where != "hub": UI.button(v, "RESTART FROM CHECKPOINT", func(): G.main.unpause(); G.level.retry()); UI.button(v, "ABORT TO OPERATIONS", func(): G.main.unpause(); G.main.go("hub"))
	UI.button(v, "QUIT TO TITLE", func(): G.save(); G.main.unpause(); G.main.go("title"))

func controls(back: Callable) -> void:
	clear(); dim(.85); set_meta("esc", back); var v := panel(860, 500); UI.label(v, "CONTROLS", 40, UI.LINE, true); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 34); g.add_theme_constant_override("v_separation", 7); v.add_child(g)
	for r in [["W A S D", "Move  (up and down on a rope)"], ["SHIFT", "Sprint"], ["CTRL / C", "Crouch, hold / toggle"], ["Q  E", "Lean"], ["F", "Interact, hold for some actions"], ["LMB  RMB", "Fire / aim, or raise shield"], ["R", "Reload"], ["V", "Melee or shield bash"], ["1  2", "Primary / sidearm"], ["T", "Torch"], ["N", "Night vision"], ["B", "Rebreather"], ["H", "Trauma kit"], ["J", "Swap battery"], ["G", "Throw noisemaker"], ["X", "Throw flare"], ["Z", "Drop chem-light"], ["SPACE", "Jump"]]: UI.label(g, r[0], 22, UI.LINE, true); UI.label(g, r[1], 22)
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

func briefing(accept: Callable, sel := -1) -> void:
	clear(); dim(.75); set_meta("esc", shut); var v := panel(1080, 640); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 40); v.add_child(h); var l := VBoxContainer.new(); l.custom_minimum_size.x = 610; l.add_theme_constant_override("separation", 10); h.add_child(l); var sec := ShaftMap.new(); sec.custom_minimum_size = Vector2(380, 560); h.add_child(sec)
	var i: int = clampi(sel if sel >= 0 else G.next() if G.progress.accepted else 0, 0, G.MISSIONS.size() - 1); var q: Dictionary = G.MISSIONS[i]; sec.level = q.level; var tb := HBoxContainer.new(); tb.add_theme_constant_override("separation", 8); l.add_child(tb)
	for k in G.MISSIONS.size(): if G.unlocked(k): var tbn := UI.button(tb, "MISSION %d" % (k + 1), func(): briefing(accept, k), 150); tbn.disabled = k == i
	UI.label(l, q.title, 60, UI.LINE, true); UI.rich(l, q.text, 24); var ob := ""
	for k in q.tasks.size(): ob += "\n%d.  %s" % [k + 1, q.tasks[k]]
	UI.rich(l, "[color=#ffb84d]OBJECTIVES[/color]" + ob, 23); UI.rich(l, "[color=#ff6a4d]HAZARDS[/color]\n" + q.haz, 23)
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 12); v.add_child(b); UI.button(b, "ACCEPT MISSION" if not G.progress.accepted or G.progress.sel != i else "UNDERSTOOD", func(): G.progress.sel = i; shut(); accept.call(), 230).grab_focus(); UI.button(b, "NOT YET", shut, 150)

func choice(head: String, body: String, a: String, ca: Callable, b_: String, cb: Callable) -> void:
	clear(); dim(.6); set_meta("esc", func(): pass); var v := panel(820, 320); UI.label(v, head, 46, UI.LINE, true); var r := UI.rich(v, body, 25); r.custom_minimum_size.x = 760; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); UI.button(h, a, func(): shut(); ca.call(), 340); UI.button(h, b_, func(): shut(); cb.call(), 340)

func dead(why: String) -> void:
	clear(); dim(.0); set_meta("esc", func(): pass); var v := column(110, 300, 420); UI.label(v, "SIGNAL LOST", 84, Color(.8, .12, .08), true); UI.label(v, why, 25, Color(UI.TXT, .75)); if Net.client(): UI.label(v, "%s can restart from the checkpoint." % Net.roster.get(1, {}).get("name", "The host"), 25, UI.LINE); UI.button(v, "LEAVE SQUAD", func(): Net.leave(); G.main.go("title")); return
	UI.button(v, "TRY AGAIN FROM CHECKPOINT", func(): shut(); G.level.retry()).grab_focus(); if Net.on: UI.button(v, "BACK TO THE LOBBY", func(): Net.to_lobby()); return
	UI.button(v, "RETURN TO OPERATIONS", func(): shut(); G.main.go("hub"))

func debrief(head: String, body: String, s: Dictionary, next: Callable) -> void:
	clear(); dim(.88); set_meta("esc", func(): pass); var v := panel(860, 480); UI.label(v, head, 58, UI.LINE, true); var r := UI.rich(v, body, 25); r.custom_minimum_size.x = 800; var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 8); v.add_child(g); var acc := 0 if s.shots == 0 else int(100.0 * s.hits / s.shots)
	for q in [["Time below", "%d:%02d" % [int(s.time) / 60, int(s.time) % 60]], ["Creatures killed", str(s.kills)], ["Shots fired", str(s.shots)], ["Accuracy", "%d%%" % acc], ["Damage taken", str(int(s.dmg))], ["Rating", _rate(s)]]: UI.label(g, q[0], 23, Color(UI.TXT, .65)); UI.label(g, q[1], 27, Color.WHITE, true)
	UI.button(v, "RETURN TO OPERATIONS" if not Net.on else "BACK TO THE LOBBY", func(): shut(); next.call(), 300).grab_focus()

func _rate(s: Dictionary) -> String: return "GHOST" if s.kills == 0 else "CLEAN" if s.dmg < 40 else "SCARRED" if s.dmg < 160 else "BARELY"
