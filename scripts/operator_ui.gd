class_name OperatorUI
extends CanvasLayer
## Locker screen: build an operator nobody will mistake for someone else.

signal closed
var a: Dictionary
var root: Control
var col: VBoxContainer
var side: VBoxContainer
var mid: SubViewportContainer
var vp := SubViewport.new()
var cam := Camera3D.new()
var op: OperatorModel
var pivot := Node3D.new()
var tab := "gear"
var view := "full"
var drag := false
var spin := 0.0
var yaw := .45
var armed := true
var code_l: LineEdit

const VIEWS := {"full": [Vector3(0, 1.02, 5.0), Vector3(0, .97, 0)], "head": [Vector3(0, 1.70, 1.55), Vector3(0, 1.62, 0)], "chest": [Vector3(0, 1.38, 2.3), Vector3(0, 1.27, 0)]}

func _ready() -> void:
	layer = 20; process_mode = Node.PROCESS_MODE_ALWAYS; a = Appearance.clean(G.appearance); root = Control.new(); root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root)
	var bg := ColorRect.new(); bg.color = Color(.013, .016, .018, 1); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	mid = SubViewportContainer.new(); mid.stretch = true; mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.offset_left = 430; mid.offset_right = -390; mid.offset_top = 20; mid.offset_bottom = -100; mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(mid); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; mid.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.013, .016, .018); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .8); e.ambient_light_energy = .22; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.1; e.glow_enabled = true; e.glow_intensity = .4; e.ssao_enabled = G.settings.gfx >= 1; e.ssao_radius = .35; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.fov = 27; vp.add_child(cam); vp.add_child(pivot); cam.position = VIEWS.full[0]; cam.look_at(VIEWS.full[1])
	for l in [[Vector3(-2.0, 2.5, 2.4), Color(1, .93, .84), 9.0, true], [Vector3(2.6, 1.7, 1.2), Color(.55, .74, 1), 4.0, false], [Vector3(.6, 2.4, -2.6), Color(.85, .92, 1), 13.0, true], [Vector3(-2.4, 1.0, -1.4), Color(1, .6, .35), 3.5, false]]:
		var o := SpotLight3D.new(); vp.add_child(o); o.look_at_from_position(l[0], Vector3(0, 1.05, 0)); o.light_color = l[1]; o.light_energy = l[2]; o.spot_range = 8; o.spot_angle = 34; o.shadow_enabled = l[3]; o.light_size = .15; o.spot_attenuation = 1.2
	var fl := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .95; cy.bottom_radius = 1.0; cy.height = .06; cy.radial_segments = 64; fl.mesh = cy; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.035, .038, .04); fm.roughness = .55; fm.metallic = .4; fl.material_override = fm; fl.position.y = -.03; pivot.add_child(fl)
	op = OperatorModel.create(a); pivot.add_child(op); _arm()
	var hd := UI.label(root, "OPERATOR", 44, UI.LINE, true); hd.position = Vector2(48, 26)
	var tabs := HBoxContainer.new(); tabs.position = Vector2(48, 92); tabs.add_theme_constant_override("separation", 6); root.add_child(tabs)
	for t in [["gear", "GEAR"], ["paint", "COLOURS"], ["id", "IDENTITY"]]: var b := UI.button(tabs, t[1], func(): tab = t[0]; view = "full" if tab != "id" else "chest"; _fill(); for c in tabs.get_children(): c.button_pressed = c.text == t[1]); b.toggle_mode = true; b.button_pressed = tab == t[0]; b.add_theme_font_override("font", G.font_b)
	var sc := ScrollContainer.new(); sc.set_anchors_preset(Control.PRESET_LEFT_WIDE); sc.offset_left = 48; sc.offset_top = 150; sc.offset_right = 440; sc.offset_bottom = -110; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; root.add_child(sc); col = VBoxContainer.new(); col.custom_minimum_size.x = 376; col.add_theme_constant_override("separation", 8); sc.add_child(col)
	var pc := PanelContainer.new(); pc.set_anchors_preset(Control.PRESET_RIGHT_WIDE); pc.offset_left = -390; pc.offset_right = -40; pc.offset_top = 90; pc.offset_bottom = -110; root.add_child(pc); side = VBoxContainer.new(); side.add_theme_constant_override("separation", 9); pc.add_child(side); _side()
	var ft := HBoxContainer.new(); ft.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); ft.offset_left = 48; ft.offset_right = -40; ft.offset_top = -84; ft.offset_bottom = -34; ft.add_theme_constant_override("separation", 10); root.add_child(ft)
	for v in [["full", "FULL BODY"], ["chest", "CHEST"], ["head", "HEAD"]]: UI.button(ft, v[1], func(): view = v[0])
	UI.button(ft, "FRONT / BACK", func(): yaw += PI); UI.button(ft, "WEAPON", func(): armed = not armed; _arm()); var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ft.add_child(sp); UI.button(ft, "CANCEL", _cancel); UI.button(ft, "SAVE OPERATOR", _save, 210)
	_fill(); if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _arm() -> void: op.arm(G.loadout.primary if armed else "", G.loadout.att["pistol" if G.loadout.primary == "shield" else G.loadout.primary])

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == 1: drag = e.pressed and mid.get_global_rect().has_point(e.position)
	elif e is InputEventMouseMotion and drag: yaw += e.relative.x * .009
	elif e.is_action_pressed("pause"): get_viewport().set_input_as_handled(); _cancel()

func _process(dt: float) -> void:
	pivot.rotation.y = lerp_angle(pivot.rotation.y, yaw, minf(1, dt * 9)); var v: Array = VIEWS[view]; cam.position = cam.position.lerp(v[0], minf(1, dt * 6)); cam.look_at(cam.position + (v[1] - v[0]))

func _save() -> void: G.appearance = Appearance.clean(a); G.save(); closed.emit(); queue_free()
func _cancel() -> void: closed.emit(); queue_free()

func _pick(k: String, v) -> void:
	a[k] = v; a = Appearance.clean(a); op.apply(a); if code_l: code_l.text = Appearance.encode(a)
	_fill()

func _step(k: String, by: int, focus: String) -> void:
	if focus != "": view = focus
	_pick(k, posmod(a[k] + by, Appearance.COUNT[k]))

func _row(title: String, k: String, focus := "") -> void: ## < option > selector
	UI.label(col, title, 18, Color(UI.TXT, .6), true); var h := HBoxContainer.new(); col.add_child(h); 
	var b0 := UI.button(h, "<", func(): _step(k, -1, focus)); b0.custom_minimum_size.x = 46; var l := UI.label(h, Appearance.PARTS[k][a[k]], 24, Color.WHITE, true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var b1 := UI.button(h, ">", func(): _step(k, 1, focus)); b1.custom_minimum_size.x = 46

func _swatches(title: String, k: String, list: Array) -> void:
	var nm: String = list[a[k]][0] if typeof(list[0]) == TYPE_ARRAY else "%d of %d" % [a[k] + 1, list.size()]; UI.label(col, "%s:  %s" % [title, nm], 18, Color(UI.TXT, .75), true); var f := GridContainer.new(); f.columns = 5; f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); col.add_child(f)
	for i in list.size():
		var c := Color(list[i][1] if typeof(list[i]) == TYPE_ARRAY else list[i]); var b := Button.new(); b.custom_minimum_size = Vector2(64, 40); b.tooltip_text = list[i][0] if typeof(list[i]) == TYPE_ARRAY else ""
		for s in ["normal", "hover", "pressed", "focus"]: var st := StyleBoxFlat.new(); st.bg_color = c.lightened(.12) if s == "hover" else c; st.set_border_width_all(4 if a[k] == i else (2 if s in ["hover", "focus"] else 0)); st.border_color = Color.WHITE if a[k] == i else UI.LINE; b.add_theme_stylebox_override(s, st)
		b.pressed.connect(func(): Snd.play("ui_ok", -6, 1, "UI"); _pick(k, i)); f.add_child(b)

func _fill() -> void:
	for c in col.get_children(): col.remove_child(c); c.queue_free()
	match tab:
		"gear": _row("HEADGEAR", "helmet", "head"); _row("FACE", "mask", "head"); _row("VEST", "vest", "chest"); _row("BACK", "pack", "full"); _row("BUILD", "build", "full")
		"paint": _swatches("IDENTITY COLOUR", "accent", Appearance.ACCENT); UI.label(col, "Glows faintly on the arms, helmet and pack.\nThis is how your squad knows you in the dark.", 18, Color(UI.TXT, .55)); _swatches("SUIT", "suit", Appearance.SUIT); _row("SUIT PATTERN", "pattern"); _swatches("GEAR", "gear", Appearance.GEAR)
		"id":
			UI.label(col, "CALLSIGN", 18, Color(UI.TXT, .6), true); var le := LineEdit.new(); le.text = a.callsign; le.max_length = 10; le.add_theme_font_size_override("font_size", 28); le.text_changed.connect(func(t): a.callsign = Appearance.clean({"callsign": t}).callsign; code_l.text = Appearance.encode(a)); le.text_submitted.connect(func(_t): le.text = a.callsign; le.release_focus()); col.add_child(le)
			UI.label(col, "NUMBER", 18, Color(UI.TXT, .6), true); var h := HBoxContainer.new(); col.add_child(h)
			for s in [-10, -1]: UI.button(h, str(s), func(): _pick("number", posmod(a.number + s, 100)))
			var l := UI.label(h, "%02d" % a.number, 34, UI.LINE, true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for s in [1, 10]: UI.button(h, "+%d" % s, func(): _pick("number", posmod(a.number + s, 100)))
			_row("SHOULDER EMBLEM", "emblem", "chest"); _swatches("SKIN", "skin", Appearance.SKIN); _swatches("EYES", "eyes", Appearance.EYES)

func _side() -> void:
	UI.label(side, "STARTING POINTS", 22, UI.LINE, true)
	for p in Appearance.PRESETS: UI.button(side, p, func(): _use(Appearance.PRESETS[p]))
	UI.button(side, "SURPRISE ME", func(): var r := Appearance.random(); r.callsign = a.callsign; _use(r)); var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; side.add_child(sp)
	UI.label(side, "OPERATOR CODE", 22, UI.LINE, true); var r := UI.rich(side, "Copy it to share this look, or paste one here.", 19); r.custom_minimum_size.x = 290; code_l = LineEdit.new(); code_l.text = Appearance.encode(a); code_l.add_theme_font_override("font", G.mono); code_l.add_theme_font_size_override("font_size", 19); side.add_child(code_l); var h := HBoxContainer.new(); side.add_child(h)
	UI.button(h, "COPY", func(): DisplayServer.clipboard_set(code_l.text)); UI.button(h, "USE CODE", _paste)

func _paste() -> void:
	var d := Appearance.decode(code_l.text)
	if d.is_empty(): Snd.play("ui_bad", -4, 1, "UI"); code_l.text = Appearance.encode(a)
	else: _use(d)

func _use(d: Dictionary) -> void:
	for k in d: a[k] = d[k]
	a = Appearance.clean(a); op.apply(a); code_l.text = Appearance.encode(a); _fill()
