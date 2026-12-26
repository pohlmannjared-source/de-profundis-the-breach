class_name LoadoutUI
extends CanvasLayer
## Armoury bench: weapon, attachments and gear against a weight limit, with a live 3D view.

signal closed
var tab := "primary"
var root: Control
var left: VBoxContainer
var mid: SubViewportContainer
var vp := SubViewport.new()
var pivot := Node3D.new()
var shown: Node3D
var right: VBoxContainer
var wbar: ProgressBar
var wlab: Label
var show_id := ""
var drag := false
var spin := .5
var done: Button

func _ready() -> void:
	layer = 20; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root)
	var bg := ColorRect.new(); bg.color = Color(.015, .018, .02, .90); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	mid = SubViewportContainer.new(); mid.stretch = true; mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.offset_left = 390; mid.offset_right = -470; mid.offset_top = 90; mid.offset_bottom = -110; root.add_child(mid); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; mid.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .8); e.ambient_light_energy = .35; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.4; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var cam := Camera3D.new(); cam.fov = 28; cam.position = Vector3(0, .05, 1.75); vp.add_child(cam); vp.add_child(pivot)
	for l in [[Vector3(-1.6, 1.6, 1.4), Color(1, .92, .82), 5.0], [Vector3(1.8, .5, .6), Color(.6, .78, 1), 3.5], [Vector3(.2, 1.0, -1.8), Color(1, 1, 1), 5.0]]:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = 6; vp.add_child(o)
	var hd := UI.label(root, "ARMOURY", 44, UI.LINE, true); hd.position = Vector2(48, 28); UI.label(root, "Everything you take has weight. A heavy operator is slower, and louder.", 21, Color(UI.TXT, .7)).position = Vector2(222, 46)
	var ls := ScrollContainer.new(); ls.set_anchors_preset(Control.PRESET_LEFT_WIDE); ls.offset_left = 48; ls.offset_top = 104; ls.offset_right = 400; ls.offset_bottom = -110; root.add_child(ls); left = VBoxContainer.new(); left.custom_minimum_size.x = 340; left.add_theme_constant_override("separation", 7); ls.add_child(left)
	var pc := PanelContainer.new(); pc.set_anchors_preset(Control.PRESET_RIGHT_WIDE); pc.offset_left = -470; pc.offset_right = -40; pc.offset_top = 90; pc.offset_bottom = -110; root.add_child(pc); right = VBoxContainer.new(); right.add_theme_constant_override("separation", 9); pc.add_child(right)
	var ft := HBoxContainer.new(); ft.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); ft.offset_left = 48; ft.offset_right = -40; ft.offset_top = -84; ft.offset_bottom = -34; ft.add_theme_constant_override("separation", 16); root.add_child(ft)
	wlab = UI.label(ft, "", 25, UI.TXT, true); wlab.custom_minimum_size.x = 250; wbar = ProgressBar.new(); wbar.show_percentage = false; wbar.max_value = G.CAP; wbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; wbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; wbar.custom_minimum_size.y = 10; ft.add_child(wbar)
	UI.button(ft, "RESET", func(): G.loadout = G.DEFAULT.duplicate(true); _all()); done = UI.button(ft, "CONFIRM LOADOUT", _close, 220)
	_all()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"): get_viewport().set_input_as_handled(); _close()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == 1: drag = e.pressed and mid.get_global_rect().has_point(e.position)
	elif e is InputEventMouseMotion and drag: pivot.rotation.y += e.relative.x * .008; pivot.rotation.x = clampf(pivot.rotation.x + e.relative.y * .005, -.7, .7); spin = 0.0

func _process(dt: float) -> void: pivot.rotation.y += dt * spin * .5

func _close() -> void:
	if G.weight() > G.CAP: Snd.play("ui_bad", -4, 1, "UI"); return
	G.save(); closed.emit(); queue_free()

func _all() -> void: _left(); _show(); _right()

func _clear(n: Node) -> void:
	for c in n.get_children(): n.remove_child(c); c.queue_free()

func _left() -> void:
	_clear(left)
	for t in [["primary", "PRIMARY"], ["pistol", "SIDEARM"], ["gear", "FIELD GEAR"], ["protect", "PROTECTION"]]:
		var b := UI.button(left, t[1], func(): tab = t[0]; _all()); b.toggle_mode = true; b.button_pressed = tab == t[0]; b.add_theme_font_override("font", G.font_b)
		if tab != t[0]: continue
		var bx := VBoxContainer.new(); var mg := MarginContainer.new(); mg.add_theme_constant_override("margin_left", 20); mg.add_child(bx); left.add_child(mg)
		if tab == "primary":
			for w in ["carbine", "shotgun", "shield"]:
				var q := UI.button(bx, G.WEAPONS[w].name, func(): G.loadout.primary = w; _all()); q.toggle_mode = true; q.button_pressed = G.loadout.primary == w
			_att(bx, G.loadout.primary)
		elif tab == "pistol": _att(bx, "pistol")
		elif tab == "gear":
			for g in G.GEAR:
				if g == "mags_c" and G.loadout.primary != "carbine" or g == "shells" and G.loadout.primary != "shotgun": continue
				var r := HBoxContainer.new(); bx.add_child(r); var l := UI.label(r, G.GEAR[g][0], 21); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				UI.button(r, "-", func(): G.loadout.gear[g] = maxi(0, G.loadout.gear[g] - 1); show_id = g; _all()); var n := UI.label(r, str(G.loadout.gear[g]), 25, UI.LINE, true); n.custom_minimum_size.x = 26; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; UI.button(r, "+", func(): G.loadout.gear[g] = mini(G.GEAR[g][2], G.loadout.gear[g] + 1); show_id = g; _all())
		else:
			for i in G.ARMOUR.size():
				var q := UI.button(bx, "%s   %.1f kg" % [G.ARMOUR[i][0], G.ARMOUR[i][1]], func(): G.loadout.armour = i; _all()); q.toggle_mode = true; q.button_pressed = int(G.loadout.armour) == i
			for k in G.TOGGLES: var q := UI.button(bx, "%s   %.1f kg" % [G.TOGGLES[k][0], G.TOGGLES[k][1]], func(): G.loadout[k] = not G.loadout[k]; show_id = k; _all()); q.toggle_mode = true; q.button_pressed = G.loadout[k]

func _att(bx: Node, w: String) -> void:
	for s in G.ALLOWED[w]:
		UI.label(bx, {"optic": "OPTIC", "muzzle": "MUZZLE", "under": "FOREGRIP", "light": "LIGHT"}[s], 18, Color(UI.TXT, .6), true); var f := HFlowContainer.new(); bx.add_child(f)
		for o in G.ATTACH[s]: var q := UI.button(f, o[1], func(): G.loadout.att[w][s] = o[0]; _all()); q.toggle_mode = true; q.button_pressed = G.loadout.att[w].get(s, "none") == o[0]; q.add_theme_font_size_override("font_size", 20)

func _show() -> void:
	if shown: shown.queue_free()
	var id: String = G.loadout.primary
	if tab == "pistol": id = "pistol"
	if tab == "gear": id = show_id if G.GEAR.has(show_id) else "medkit"
	if tab == "protect": id = "rebreather"
	if G.WEAPONS.has(id): shown = WeaponModel.create(id, G.loadout.att[id])
	else: shown = LevelLoader.fetch({"mags_c": "ammobox", "shells": "ammobox", "mags_p": "ammobox", "chem": "chemlight"}.get(id, id)).instantiate()
	pivot.add_child(shown); var ab := AABB(); var first := true
	for m in shown.find_children("*", "MeshInstance3D", true, false): var b: AABB = shown.global_transform.affine_inverse() * m.global_transform * m.get_aabb(); ab = b if first else ab.merge(b); first = false
	var k := .80 / maxf(ab.size.length(), .01); shown.scale = Vector3.ONE * k; shown.position = -ab.get_center() * k; if spin > 0: pivot.rotation.y = 1.15

func _right() -> void:
	_clear(right); var l: Dictionary = G.loadout; var w := G.weight(); wbar.value = w; wlab.text = "%.1f / %.0f kg" % [w, G.CAP]; var over := w > G.CAP; wlab.add_theme_color_override("font_color", Color(1, .35, .25) if over else UI.TXT); done.disabled = over; done.text = "TOO HEAVY" if over else "CONFIRM LOADOUT"
	var f := StyleBoxFlat.new(); f.bg_color = Color(1, .3, .2) if over else UI.LINE; wbar.add_theme_stylebox_override("fill", f)
	var id: String = l.primary if tab != "pistol" else "pistol"
	if tab in ["primary", "pistol"]:
		var d: Dictionary = G.WEAPONS[id]; UI.label(right, d.name.to_upper(), 34, UI.LINE, true); var r := UI.rich(right, d.desc); r.custom_minimum_size.y = 80
		if d.has("dmg"):
			var a: Dictionary = l.att[id]; var sup: bool = a.get("muzzle") == "suppressor"; UI.bar(right, "Damage", d.dmg * d.pellets / 160.0); UI.bar(right, "Fire rate", d.rpm / 700.0); UI.bar(right, "Accuracy", clampf(1.0 - d.spread / 4.0 + (.12 if a.get("optic", "none") != "none" else 0.0), 0, 1)); UI.bar(right, "Control", clampf(1.0 - d.recoil * (.72 if a.get("under") == "foregrip" else 1.0) / 3.6, 0, 1)); UI.bar(right, "Loudness", d.noise * (.30 if sup else 1.0) / 80.0, Color(.95, .3, .2)); UI.label(right, "Heard from about %d m" % int(d.noise * (.30 if sup else 1.0)), 20, Color(UI.TXT, .7)); UI.label(right, "Magazine: %d" % d.mag, 20, Color(UI.TXT, .7))
		else: UI.bar(right, "Protection", 1.0); UI.bar(right, "Mobility", .25)
	elif tab == "gear":
		var info := {"mags_c": "30 rounds each. Magazines are changed whole, so count your shots.", "shells": "Loose 12-gauge, thumbed in one at a time. You can fire partway through a reload.", "mags_p": "15 rounds each.", "medkit": "Closes wounds. Takes three seconds of holding still.", "flare": "Burns for 55 seconds. Never light one near methane.", "chem": "Faint green light. Drop them to mark the way back.", "noisemaker": "Screams for ten seconds. They will go to it instead of you.", "charge": "Takes a bulkhead off its hinges, and wakes up everything on the level.", "battery": "Refills torch and night vision."}
		var sid := show_id if G.GEAR.has(show_id) else "medkit"; UI.label(right, G.GEAR[sid][0].to_upper(), 34, UI.LINE, true); UI.rich(right, info[sid]); UI.label(right, "%.2f kg each" % G.GEAR[sid][1], 20, Color(UI.TXT, .7))
	else:
		UI.label(right, "PROTECTION", 34, UI.LINE, true); UI.rich(right, "Plates cut damage by %d%%.\n\nThe [b]rebreather[/b] is the only way through dead air. Below 600 metres there is always dead air.\n\n[b]Night vision[/b] gives off no light, but it eats batteries." % int(G.ARMOUR[int(l.armour)][2] * 100))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; right.add_child(sp); var drop := clampf(w / G.CAP, .3, 1.15); UI.bar(right, "Speed", clampf(1.12 - drop * .34, 0, 1)); UI.bar(right, "Footsteps", clampf((.8 + drop * .35) / 1.3, 0, 1), Color(.95, .3, .2))
	if not l.rebreather: UI.label(right, "Warning: no rebreather packed", 20, Color(1, .45, .3), true)
