class_name Inspector
extends Node3D
## Fly through any level with the world held still, and pin notes to what is wrong with it.
## Opened from the main menu, or with F8 in the middle of a solo mission.

const DIR := "user://map_notes/"
const LEVELS := [["hub", "Operations centre"], ["tutorial", "Training wing"], ["mission1", "1  Dead Air"], ["mission2", "2  Black Water"], ["mission3", "3  Load-Bearing"], ["mission4", "4  The Quiet Floor"]]
const TYPES := ["Hole or gap", "Floating", "Clipping", "Blocked or stuck", "Lighting", "Looks wrong", "Too empty", "Idea"]
const COLS := [Color(1, .25, .2), Color(1, .55, .15), Color(1, .8, .2), Color(.95, .35, .8), Color(.6, .85, 1), Color(1, 1, 1), Color(.6, .6, .7), Color(.45, 1, .55)]
const LAMP := [["LAMP", 26.0, 3.0], ["LAMP STRONG", 60.0, 7.0], ["LAMP OFF", 1.0, 0.0]]

static var notes: Array = []      ## {n, level, type, text, pos, cam, yaw, pitch, on, near, done, time}
var cam := Camera3D.new()
var lamp := OmniLight3D.new()
var sun := DirectionalLight3D.new()  ## shines the way you look, through everything
var ui := CanvasLayer.new()
var root := Control.new()
var info: Label
var help: Label
var tip: Label
var panel: Control = null
var pins := Node3D.new()
var speed := 7.0
var lit := 0
var bright := true
var power := true
var in_game := false              ## opened with F8: go back to playing afterwards
var was := {}
var keep := {}
var busy := false
var tip_t := 0.0
var aim: Label                    ## under the crosshair: the note you are looking at
var over = null                   ## that note, or nothing
var scroll := 0
static var binned: Array = []     ## what was deleted, newest last: each entry is one go, [[note, picture], ...]

static func read_notes() -> void:
	if notes.size() or not FileAccess.file_exists(DIR + "notes.json"): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + "notes.json"))
	if d is Array: notes = d.filter(func(q): return q is Dictionary and q.has("level") and q.has("pos") and q.pos is Array and q.pos.size() == 3)
static func write_notes() -> void:
	DirAccess.make_dir_recursive_absolute(DIR); var f := FileAccess.open(DIR + "notes.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(notes, "  "))
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
static func a3(v: Vector3) -> Array: return [snappedf(v.x, .01), snappedf(v.y, .01), snappedf(v.z, .01)]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; read_notes(); add_child(cam); cam.near = .03; cam.far = 400.0; cam.fov = 78.0; cam.add_child(lamp); cam.add_child(sun); sun.shadow_enabled = false; sun.light_energy = 1.3; sun.light_specular = .1; sun.rotation = Vector3(-.5, .35, 0); lamp.shadow_enabled = false; lamp.light_specular = .2; lamp.light_volumetric_fog_energy = 0.0; lamp.omni_attenuation = .8; add_child(pins)
	add_child(ui); ui.layer = 30; root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(root)
	info = UI.label(root, "", 21, UI.TXT, true); info.position = Vector2(30, 24); help = UI.label(root, "", 19, Color(UI.TXT, .8)); help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); help.offset_left = 30; help.offset_top = -84; help.offset_bottom = -20
	help.text = "[LEFT CLICK]  add a note      [RIGHT CLICK or X]  delete the note you aim at      [Z]  undo      [TAB]  notes, maps, places, export      [ESC]  menu\nW A S D  fly     SPACE / CTRL  up, down     SHIFT  fast     WHEEL  speed     L  lamp     B  bright or real light     P  power"
	for l in [info, help]: l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .9)); l.add_theme_constant_override("outline_size", 7)
	tip = UI.label(root, "", 26, UI.LINE, true); tip.set_anchors_preset(Control.PRESET_CENTER_TOP); tip.offset_left = -500; tip.offset_right = 500; tip.offset_top = 90; tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.add_theme_color_override("font_outline_color", Color.BLACK); tip.add_theme_constant_override("outline_size", 8)
	aim = UI.label(root, "", 22, Color.WHITE, true); aim.set_anchors_preset(Control.PRESET_CENTER); aim.offset_left = -400; aim.offset_right = 400; aim.offset_top = 26; aim.offset_bottom = 90; aim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; aim.add_theme_color_override("font_outline_color", Color.BLACK); aim.add_theme_constant_override("outline_size", 8)
	var x := Control.new(); x.set_anchors_preset(Control.PRESET_CENTER); x.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(x); x.draw.connect(func(): x.draw_circle(Vector2.ZERO, 5, Color(0, 0, 0, .7)); x.draw_circle(Vector2.ZERO, 3, UI.LINE))

func say(t: String) -> void: tip.text = t; tip_t = 3.0

## From the main menu: load a level just to look at it.
func open(level: String) -> void:
	busy = true; _shut(); _give_back(); if keep.is_empty(): keep = G.progress.duplicate(true)
	G.progress.intro = true; get_tree().paused = false; await G.main.go(level); G.main.menus.clear()
	for i in 12: await get_tree().physics_frame # let everything find its place
	_take(); if level.begins_with("mission"): var L = G.level; L.hoist.n.position.y = 0.0; G.level.hoist.goal = 0.0; L.hoist.gate(true, true)
	cam.global_position = _start(level); cam.rotation = Vector3(0, PI, 0); busy = false
	if notes.is_empty(): say("Aim at something and click to leave a note")
func _start(level: String) -> Vector3: return (G.level.m("station") + Vector3(0, 1.7, 0)) if level.begins_with("mission") else G.level.m("start") + Vector3(0, 1.7, 0)

## In the middle of a game: hold the world and step out of the body.
func step_out() -> void: in_game = true; var c: Transform3D = G.player.cam.global_transform; _take(); cam.global_position = c.origin; cam.rotation = Vector3(c.basis.get_euler().x, c.basis.get_euler().y, 0)

func _take() -> void:
	get_tree().paused = true; Snd.stop_all(.3); cam.current = true; var P: Player = G.player; var e: Environment = G.level.env; was = {"hud": P.hud.visible, "vm": P.vm.visible, "e": e, "amb": e.ambient_light_energy, "col": e.ambient_light_color, "vol": e.volumetric_fog_enabled, "fog": e.fog_enabled, "torch": P.torch.visible, "caves": []}
	P.hud.visible = false; P.vm.visible = false; P.torch.visible = false; P.spill.visible = false; P.vm_light.visible = false
	for m in G.level.find_children("Cave*", "MeshInstance3D", true, false): if m.visibility_range_end > 0.0: was.caves.append([m, m.visibility_range_end]); m.visibility_range_end = 0.0
	if not in_game: G.level.L.set_group("power", true)
	_light(); _pins(); _mouse(true)

func _give_back() -> void: ## leave the level as it was found
	if was.is_empty() or not is_instance_valid(G.player): was = {}; return
	var P: Player = G.player; P.hud.visible = was.hud; P.vm.visible = was.vm; P.torch.visible = was.torch; P.spill.visible = true; P.vm_light.visible = true; var e: Environment = was.e; e.ambient_light_energy = was.amb; e.ambient_light_color = was.col; e.volumetric_fog_enabled = was.vol; e.fog_enabled = was.fog
	for q in was.caves: if is_instance_valid(q[0]): q[0].visibility_range_end = q[1]
	P.cam.current = true; was = {}

func leave() -> void:
	_shut(); _give_back()
	if in_game: G.main.inspector = null; G.main.unpause(); queue_free(); return
	if keep.size(): G.progress = keep
	G.main.inspector = null; get_tree().paused = false; await G.main.go("title"); queue_free()

func _light() -> void:
	var e: Environment = was.e; sun.visible = bright; lamp.omni_range = LAMP[lit][1]; lamp.light_energy = LAMP[lit][2]; e.ambient_light_energy = maxf(1.9, was.amb) if bright else was.amb; e.ambient_light_color = Color(.85, .88, .92) if bright else was.col; e.volumetric_fog_enabled = was.vol and not bright; e.fog_enabled = was.fog and not bright

func _mouse(grab: bool) -> void: if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if grab else Input.MOUSE_MODE_VISIBLE

func _process(dt: float) -> void:
	tip_t -= dt; tip.modulate.a = clampf(tip_t, 0, 1)
	if busy or was.is_empty() or panel != null: over = null; aim.text = ""; return
	var k := func(c: Key) -> float: return 1.0 if Input.is_physical_key_pressed(c) else 0.0
	var v: Vector3 = cam.global_basis * Vector3(k.call(KEY_D) - k.call(KEY_A), 0, k.call(KEY_S) - k.call(KEY_W)) + Vector3.UP * (k.call(KEY_SPACE) + k.call(KEY_E) - k.call(KEY_CTRL) - k.call(KEY_Q))
	if v.length() > .01: cam.global_position += v.limit_length(1.0) * speed * (4.0 if k.call(KEY_SHIFT) > 0 else 1.0) * dt
	over = _aimed(); aim.text = "NOTE %d      [X]  delete" % int(over.n) if over != null else ""
	var p := cam.global_position; info.text = "%s      x %.1f   y %.1f   z %.1f      near \"%s\"      speed %.0f      %s      %d notes here" % [_name(G.main.where), p.x, p.y, p.z, _near(p), speed, "BRIGHT" if bright else "REAL LIGHT", notes.filter(func(q): return q.level == G.main.where).size()]

## The note whose pin is nearest the crosshair, if it is close to it.
func _aimed() -> Variant:
	var f := -cam.global_basis.z; var best = null; var ba := deg_to_rad(4.5)
	for q in notes:
		if q.level != G.main.where or q.get("done", false): continue
		var d := v3(q.pos) - cam.global_position; if d.length() < .05: continue
		var a := f.angle_to(d); if a < ba: ba = a; best = q
	return best

func _name(l: String) -> String:
	for q in LEVELS: if q[0] == l: return q[1].to_upper()
	return l
func _near(p: Vector3) -> String: ## the closest named place, so a note can be found again
	var b := ""; var bd := 1e9
	for k in G.level.L.marks: var d: float = G.level.L.marks[k].distance_to(p); if d < bd: bd = d; b = k
	return b

func _input(e: InputEvent) -> void:
	if busy or was.is_empty(): return
	if panel != null:
		if e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ESCAPE, KEY_TAB]: get_viewport().set_input_as_handled(); _shut()
		return
	if e is InputEventMouseMotion: cam.rotation.y -= e.screen_relative.x * .0021 * G.settings.sens; cam.rotation.x = clampf(cam.rotation.x - e.screen_relative.y * .0021 * G.settings.sens, -1.55, 1.55)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT: _mark()
		elif e.button_index == MOUSE_BUTTON_RIGHT: _zap()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: speed = minf(60.0, speed * 1.25)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: speed = maxf(.6, speed / 1.25)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_N: _mark()
			KEY_X, KEY_DELETE, KEY_BACKSPACE: _zap()
			KEY_Z: _undo()
			KEY_TAB, KEY_ESCAPE: _menu()
			KEY_L: lit = (lit + 1) % 3; _light(); say(LAMP[lit][0])
			KEY_B: bright = not bright; _light(); say("BRIGHT" if bright else "AS IN THE GAME")
			KEY_P: power = not power; G.level.L.set_group("power", power); say("POWER ON" if power else "POWER OFF")
			KEY_F8: if in_game: leave()
			_: return
	else: return
	get_viewport().set_input_as_handled()

func _pins() -> void:
	for c in pins.get_children(): c.queue_free()
	for q in notes:
		if q.level != G.main.where or q.get("done", false): continue
		var i: int = TYPES.find(q.type); var n := Node3D.new(); pins.add_child(n); n.global_position = v3(q.pos); var l := Label3D.new(); l.text = "%d  %s\n%s" % [int(q.n), q.type.to_upper(), str(q.text).left(60)]; l.font = G.font_b; l.font_size = 40; l.outline_size = 14; l.pixel_size = .0011; l.fixed_size = true; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.modulate = COLS[maxi(0, i)]; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; l.offset = Vector2(0, 30); n.add_child(l)
		var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = .05; sp.height = .10; s.mesh = sp; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = COLS[maxi(0, i)]; m.no_depth_test = true; s.material_override = m; n.add_child(s)

## Click: take a picture of the view, then ask what is wrong.
func _mark() -> void:
	var o := cam.global_position; var f := -cam.global_basis.z; var r := PhysicsRayQueryParameters3D.create(o, o + f * 80.0, 1 | 32); r.hit_back_faces = true; var h := get_world_3d().direct_space_state.intersect_ray(r)
	var q := {"n": 1, "level": G.main.where, "type": TYPES[0], "text": "", "pos": a3(h.position if h else o + f * 3.0), "cam": a3(o), "yaw": snappedf(cam.rotation.y, .001), "pitch": snappedf(cam.rotation.x, .001), "on": _what(h.collider) if h else "nothing", "near": "", "done": false, "time": Time.get_datetime_string_from_system(false, true)}
	for x in notes: q.n = maxi(int(q.n), int(x.n) + 1)
	q.near = _near(v3(q.pos)); if in_game: q.cp = G.level.get("cp")
	busy = true; ui.visible = false
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null; ui.visible = true; busy = false
	if im != null and not im.is_empty(): var w := mini(1280, im.get_width()); im.resize(w, int(float(im.get_height()) * w / im.get_width()), Image.INTERPOLATE_LANCZOS)
	_ask(q, im)

func _what(c: Object) -> String: ## name of the thing hit, as it is called in the project
	var n: Node = c as Node; var l := []
	while n and n != G.level and l.size() < 4:
		if not String(n.name).begins_with("@"): l.append(String(n.name))
		n = n.get_parent()
	return " < ".join(l) if l.size() else "unnamed"

func _pane(w: float, h: float) -> VBoxContainer:
	_shut(); _mouse(false); panel = Control.new(); panel.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(panel); var d := ColorRect.new(); d.color = Color(0, 0, 0, .35); d.set_anchors_preset(Control.PRESET_FULL_RECT); panel.add_child(d)
	var pc := PanelContainer.new(); pc.set_anchors_preset(Control.PRESET_CENTER); pc.offset_left = -w / 2; pc.offset_right = w / 2; pc.offset_top = -h / 2; pc.offset_bottom = h / 2; panel.add_child(pc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); pc.add_child(v); return v
func _shut() -> void:
	if panel: panel.queue_free(); panel = null
	if not was.is_empty(): _mouse(true)

func _ask(q: Dictionary, im: Image) -> void:
	var fresh := not notes.has(q); var v := _pane(760, 470); UI.label(v, "NOTE %d" % int(q.n), 34, UI.LINE, true); UI.label(v, "near \"%s\"   x %.1f  y %.1f  z %.1f" % [q.near, q.pos[0], q.pos[1], q.pos[2]], 19, Color(UI.TXT, .65))
	var f := HFlowContainer.new(); v.add_child(f); var bs := []; var pick := [q.type]
	for t in TYPES: var b := UI.button(f, t, func(): pick[0] = t; for o in bs: o.button_pressed = o.text == t); b.toggle_mode = true; b.button_pressed = t == q.type; b.focus_mode = Control.FOCUS_NONE; bs.append(b)
	var te := TextEdit.new(); te.placeholder_text = "What is wrong here? (ENTER saves)"; te.text = q.text; te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY; te.size_flags_vertical = Control.SIZE_EXPAND_FILL; te.custom_minimum_size.y = 120; te.add_theme_font_size_override("font_size", 25); te.add_theme_font_override("font", G.font); v.add_child(te)
	var keep_ := func():
		q.type = pick[0]; q.text = te.text.strip_edges()
		if fresh: notes.append(q)
		if im != null and not im.is_empty(): DirAccess.make_dir_recursive_absolute(DIR); im.save_jpg(DIR + "note_%03d.jpg" % int(q.n), .85)
		write_notes(); _shut(); _pins(); say("NOTE %d SAVED" % int(q.n)); Snd.play("ui_ok", -4, 1, "UI")
	te.gui_input.connect(func(e: InputEvent): if e is InputEventKey and e.pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER] and not e.shift_pressed: te.accept_event(); keep_.call())
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); UI.button(h, "SAVE NOTE", keep_, 180); UI.button(h, "CANCEL", _shut, 140)
	if not fresh: UI.button(h, "DELETE", func(): _delete(q); _shut(), 140)
	te.grab_focus()

func _delete(q: Dictionary) -> void: _bin([q])
func _zap() -> void: ## right click or X: the one under the crosshair
	var q = _aimed()
	if q == null: say("AIM AT A NOTE TO DELETE IT"); return
	_bin([q])

func _bin(l: Array) -> void: ## pictures are kept in memory until the game is closed, so that a slip can be undone
	if l.is_empty(): return
	var gone := []
	for q in l.duplicate():
		var f := DIR + "note_%03d.jpg" % int(q.n); gone.append([q, FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else PackedByteArray()]); notes.erase(q)
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	binned.append(gone); if binned.size() > 30: binned.pop_front()
	write_notes(); _pins(); Snd.play("ui_ok", -6, .7, "UI"); say(("NOTE %d DELETED" % int(l[0].n) if gone.size() == 1 else "%d NOTES DELETED" % gone.size()) + "      [Z]  UNDO")

func _undo() -> void:
	if binned.is_empty(): say("NOTHING TO UNDO"); return
	var back: Array = binned.pop_back()
	for g in back:
		var q: Dictionary = g[0]
		if notes.any(func(x): return int(x.n) == int(q.n)): q.n = notes.reduce(func(m, x): return maxi(m, int(x.n)), 0) + 1 # its number has been used since
		notes.append(q)
		if g[1].size(): var f := FileAccess.open(DIR + "note_%03d.jpg" % int(q.n), FileAccess.WRITE); if f: f.store_buffer(g[1])
	notes.sort_custom(func(x, y): return int(x.n) < int(y.n)); write_notes(); _pins(); say("%d %s BACK" % [back.size(), "NOTE" if back.size() == 1 else "NOTES"])

## A button for several at once: the first press asks, the second does it.
func _many(p: Control, t: String, l: Array) -> void:
	var b := UI.button(p, "%s  (%d)" % [t, l.size()], func(): pass); b.disabled = l.is_empty(); b.add_theme_font_size_override("font_size", 18); var sure := [false]
	b.pressed.connect(func():
		if sure[0]: _bin(l); _menu(); return
		sure[0] = true; b.text = "PRESS AGAIN: DELETE %d" % l.size(); b.modulate = Color(1, .5, .4))

func fly_to(p: Vector3, yaw: float, pitch: float) -> void: cam.global_position = p; cam.rotation = Vector3(pitch, yaw, 0)

func _menu() -> void:
	var at := scroll; var v := _pane(1160, 640); var top := HBoxContainer.new(); v.add_child(top); var t := UI.label(top, "MAP INSPECTOR", 38, UI.LINE, true); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not in_game: UI.button(top, "MAIN MENU", leave, 150)
	UI.button(top, "KEEP LOOKING" if not in_game else "BACK TO THE GAME", _shut if not in_game else leave, 200)
	var h := HBoxContainer.new(); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 26); v.add_child(h); var a := VBoxContainer.new(); a.custom_minimum_size.x = 700; h.add_child(a); var b := VBoxContainer.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	UI.label(a, "NOTES   (click one to go there)", 22, Color.WHITE, true); var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; a.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l)
	if notes.is_empty(): UI.label(l, "None yet. Aim at a problem and left-click.", 21, Color(UI.TXT, .6))
	var s := notes.duplicate(); sc.get_v_scroll_bar().value_changed.connect(func(x): scroll = int(x)); s.sort_custom(func(x, y): return [int(x.level != G.main.where), x.level, int(x.n)] < [int(y.level != G.main.where), y.level, int(y.n)])
	for q in s:
		var r := HBoxContainer.new(); l.add_child(r); var g := UI.button(r, "%d  %s   %s   %s" % [int(q.n), _name(q.level).get_slice("  ", 1) if q.level.begins_with("mission") else _name(q.level), q.type, str(q.text).replace("\n", " ")], func(): _go(q)); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.clip_text = true; g.add_theme_font_size_override("font_size", 20); if q.get("done", false): g.modulate.a = .45
		UI.button(r, "DONE" if not q.get("done", false) else "REOPEN", func(): q.done = not q.get("done", false); write_notes(); _pins(); _menu()).add_theme_font_size_override("font_size", 18); if q.level == G.main.where: UI.button(r, "EDIT", func(): _ask(q, null)).add_theme_font_size_override("font_size", 18)
		var del := UI.button(r, "X", func(): _bin([q]); _menu(), 44); del.add_theme_font_size_override("font_size", 18); del.modulate = Color(1, .55, .45); del.tooltip_text = "Delete this note"
	var dl := HBoxContainer.new(); dl.add_theme_constant_override("separation", 10); a.add_child(dl); _many(dl, "DELETE DONE", notes.filter(func(q): return q.get("done", false))); _many(dl, "DELETE THIS MAP", notes.filter(func(q): return q.level == G.main.where)); _many(dl, "DELETE ALL", notes.duplicate())
	var un := UI.button(dl, "UNDO DELETE", func(): _undo(); _menu()); un.disabled = binned.is_empty(); un.add_theme_font_size_override("font_size", 18)
	var ex := HBoxContainer.new(); ex.add_theme_constant_override("separation", 10); a.add_child(ex); var c := UI.button(ex, "COPY NOTES AS TEXT", func(): DisplayServer.clipboard_set(report()); say("COPIED.  PASTE THEM INTO THE CHAT")); c.disabled = notes.is_empty(); var z := UI.button(ex, "SAVE NOTES AND PICTURES TO DESKTOP", _export); z.disabled = notes.is_empty()
	if not in_game:
		UI.label(b, "MAPS", 22, Color.WHITE, true)
		for q in LEVELS: var g := UI.button(b, q[1], func(): open(q[0])); g.toggle_mode = true; g.button_pressed = q[0] == G.main.where; g.add_theme_font_size_override("font_size", 20)
	UI.label(b, "PLACES HERE", 22, Color.WHITE, true); var ps := ScrollContainer.new(); ps.size_flags_vertical = Control.SIZE_EXPAND_FILL; ps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; b.add_child(ps); var pf := HFlowContainer.new(); pf.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ps.add_child(pf)
	var rx := RegEx.create_from_string("^[a-z]{3,}$"); var names: Array = G.level.L.marks.keys().filter(func(k): return rx.search(k) != null); names.sort()
	for k in names: var g := UI.button(pf, k, func(): fly_to(G.level.m(k) + Vector3(0, 1.7, 0), cam.rotation.y, 0.0); _shut()); g.add_theme_font_size_override("font_size", 18)
	await get_tree().process_frame; await get_tree().process_frame # the list stays where it was
	if is_instance_valid(sc): sc.scroll_vertical = at

func _go(q: Dictionary) -> void:
	if q.level != G.main.where:
		if in_game: say("THAT NOTE IS ON ANOTHER MAP"); return
		await open(q.level)
	_shut(); fly_to(v3(q.cam), q.yaw, q.pitch)

static func report() -> String:
	var t := "DE PROFUNDIS MAP NOTES   version %s   %s\n" % [Net.VERSION, Time.get_date_string_from_system()]
	for lv in LEVELS:
		var l := notes.filter(func(q): return q.level == lv[0]); if l.is_empty(): continue
		t += "\n== %s (%s)\n" % [lv[1], lv[0]]
		for q in l: t += "#%d [%s]%s %s\n    at %s near \"%s\", on %s, seen from %s yaw %.2f pitch %.2f%s\n" % [int(q.n), q.type, " (done)" if q.get("done", false) else "", q.text if q.text != "" else "(no text)", str(q.pos), q.near, q.on, str(q.cam), q.yaw, q.pitch, ", checkpoint %d" % int(q.cp) if q.get("cp") != null else ""]
	return t

func _export() -> void:
	var d := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP); if d == "" or not DirAccess.dir_exists_absolute(d): d = OS.get_user_data_dir()
	var p := d.path_join("De_Profundis_map_notes.zip"); var z := ZIPPacker.new(); if z.open(p) != OK: d = OS.get_user_data_dir(); p = d.path_join("De_Profundis_map_notes.zip"); if z.open(p) != OK: say("COULD NOT SAVE. USE COPY INSTEAD"); return
	z.start_file("notes.txt"); z.write_file(report().to_utf8_buffer()); z.close_file(); z.start_file("notes.json"); z.write_file(JSON.stringify(notes, "  ").to_utf8_buffer()); z.close_file()
	for q in notes:
		var f := "note_%03d.jpg" % int(q.n)
		if FileAccess.file_exists(DIR + f): z.start_file(f); z.write_file(FileAccess.get_file_as_bytes(DIR + f)); z.close_file()
	z.close(); say("SAVED: " + p); if DisplayServer.get_name() != "headless": OS.shell_show_in_file_manager(p)
