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
var want := ""             ## something not bought yet that is being looked at
var cash: Label

func _ready() -> void:
	layer = 20; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root)
	var bg := ColorRect.new(); bg.color = Color(.015, .018, .02, .90); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	mid = SubViewportContainer.new(); mid.stretch = true; mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.offset_left = 390; mid.offset_right = -470; mid.offset_top = 90; mid.offset_bottom = -110; root.add_child(mid); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; mid.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .8); e.ambient_light_energy = .35; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.4; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var cam := Camera3D.new(); cam.fov = 28; cam.position = Vector3(0, .05, 1.75); vp.add_child(cam); vp.add_child(pivot)
	for l in [[Vector3(-1.6, 1.6, 1.4), Color(1, .92, .82), 5.0], [Vector3(1.8, .5, .6), Color(.6, .78, 1), 3.5], [Vector3(.2, 1.0, -1.8), Color(1, 1, 1), 5.0]]:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = 6; vp.add_child(o)
	var hd := UI.label(root, "ARMOURY", 44, UI.LINE, true); hd.position = Vector2(48, 28); UI.label(root, "Everything you take has weight. A heavy operator is slower, and louder.", 21, Color(UI.TXT, .7)).position = Vector2(222, 46)
	cash = UI.label(root, "", 34, UI.LINE, true); cash.set_anchors_preset(Control.PRESET_TOP_RIGHT); cash.offset_left = -470; cash.offset_right = -40; cash.offset_top = 34; cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ls := ScrollContainer.new(); ls.set_anchors_preset(Control.PRESET_LEFT_WIDE); ls.offset_left = 48; ls.offset_top = 104; ls.offset_right = 400; ls.offset_bottom = -110; root.add_child(ls); left = VBoxContainer.new(); left.custom_minimum_size.x = 340; left.add_theme_constant_override("separation", 7); ls.add_child(left)
	var pc := PanelContainer.new(); pc.set_anchors_preset(Control.PRESET_RIGHT_WIDE); pc.offset_left = -470; pc.offset_right = -40; pc.offset_top = 90; pc.offset_bottom = -110; root.add_child(pc); right = VBoxContainer.new(); right.add_theme_constant_override("separation", 9); pc.add_child(right)
	var ft := HBoxContainer.new(); ft.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); ft.offset_left = 48; ft.offset_right = -40; ft.offset_top = -84; ft.offset_bottom = -34; ft.add_theme_constant_override("separation", 16); root.add_child(ft)
	wlab = UI.label(ft, "", 25, UI.TXT, true); wlab.custom_minimum_size.x = 250; wbar = ProgressBar.new(); wbar.show_percentage = false; wbar.max_value = G.cap(); wbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; wbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; wbar.custom_minimum_size.y = 10; ft.add_child(wbar)
	UI.button(ft, "RESET", func(): G.loadout = G.legal(G.DEFAULT.duplicate(true)); want = ""; _all()); done = UI.button(ft, "CONFIRM LOADOUT", _close, 220)
	_all()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"): get_viewport().set_input_as_handled(); _close()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == 1: drag = e.pressed and mid.get_global_rect().has_point(e.position)
	elif e is InputEventMouseMotion and drag: pivot.rotation.y += e.relative.x * .008; pivot.rotation.x = clampf(pivot.rotation.x + e.relative.y * .005, -.7, .7); spin = 0.0

func _process(dt: float) -> void: pivot.rotation.y += dt * spin * .5

func _close() -> void:
	if G.weight() > G.cap(): Snd.play("ui_bad", -4, 1, "UI"); return
	G.save(); closed.emit(); queue_free()

func _all() -> void: _left(); _show(); _right()

func _clear(n: Node) -> void:
	for c in n.get_children(): n.remove_child(c); c.queue_free()

func _left() -> void:
	_clear(left)
	for t in [["primary", "PRIMARY"], ["pistol", "SIDEARM"], ["gear", "FIELD GEAR"], ["protect", "PROTECTION AND TOOLS"]]:
		var b := UI.button(left, t[1], func(): tab = t[0]; want = ""; _all()); b.toggle_mode = true; b.button_pressed = tab == t[0]; b.add_theme_font_override("font", G.font_b)
		if tab != t[0]: continue
		var bx := VBoxContainer.new(); var mg := MarginContainer.new(); mg.add_theme_constant_override("margin_left", 20); mg.add_child(bx); left.add_child(mg)
		if tab == "primary":
			for w in G.PRIMARIES:
				var q := UI.button(bx, _tag(G.WEAPONS[w].name, w), func(): _pick(w, func(): G.loadout.primary = w)); q.toggle_mode = true; q.button_pressed = G.loadout.primary == w and want == "" or want == w; _dim(q, w)
			_att(bx, G.loadout.primary)
		elif tab == "pistol":
			for w in G.SIDES: var q := UI.button(bx, _tag(G.WEAPONS[w].name, w), func(): _pick(w, func(): G.loadout.side = w)); q.toggle_mode = true; q.button_pressed = G.loadout.side == w and want == "" or want == w; _dim(q, w)
			if G.loadout.side == "pistol": _att(bx, "pistol")
		elif tab == "gear":
			for g in G.GEAR:
				if not G.fits(g, G.loadout.primary): continue
				if not G.own(g): var q := UI.button(bx, _tag(G.GEAR[g][0], g), func(): show_id = g; want = g; _all()); q.toggle_mode = true; q.button_pressed = want == g; _dim(q, g); continue
				var r := HBoxContainer.new(); bx.add_child(r); var l := UI.label(r, G.GEAR[g][0], 21); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				UI.button(r, "-", func(): G.loadout.gear[g] = maxi(0, G.loadout.gear[g] - 1); show_id = g; want = ""; _all()); var n := UI.label(r, str(G.loadout.gear[g]), 25, UI.LINE, true); n.custom_minimum_size.x = 26; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; UI.button(r, "+", func(): G.loadout.gear[g] = mini(G.GEAR[g][2], G.loadout.gear[g] + 1); show_id = g; want = ""; _all())
		else:
			for i in G.ARMOUR.size():
				var id: String = "plates" if i == 2 else "armour"; var q := UI.button(bx, _tag("%s   %.1f kg" % [G.ARMOUR[i][0], G.ARMOUR[i][1]], id), func(): show_id = "armour"; _pick(id, func(): G.loadout.armour = i)); q.toggle_mode = true; q.button_pressed = int(G.loadout.armour) == i and want != "plates" or i == 2 and want == "plates"; _dim(q, id)
			for k in G.TOGGLES: var q := UI.button(bx, _tag("%s   %.1f kg" % [G.TOGGLES[k][0], G.TOGGLES[k][1]], k), func(): show_id = k; _pick(k, func(): G.loadout[k] = not G.loadout[k])); q.toggle_mode = true; q.button_pressed = G.loadout[k] or want == k; _dim(q, k)

func _att(bx: Node, w: String) -> void:
	for s in G.ALLOWED[w]:
		UI.label(bx, {"optic": "OPTIC", "muzzle": "MUZZLE", "under": "FOREGRIP", "light": "LIGHT"}[s], 18, Color(UI.TXT, .6), true); var f := HFlowContainer.new(); bx.add_child(f)
		for o in G.ATTACH[s]: var id: String = o[0] if not G.own_att(w, o[0]) else "none"; var q := UI.button(f, _tag(o[1], id), func(): _pick(id, func(): G.loadout.att[w][s] = o[0])); q.toggle_mode = true; q.button_pressed = G.loadout.att[w].get(s, "none") == o[0] and want != o[0] or want == o[0] and id != "none"; _dim(q, id); q.add_theme_font_size_override("font_size", 20)

func _tag(t: String, id: String) -> String: return t if G.own(id) else "%s     %s" % [t, Salvage.money(G.PRICE[id])]
func _dim(b: Button, id: String) -> void: if not G.own(id): b.add_theme_color_override("font_color", Color(.78, .66, .42) if G.progress.cash >= G.PRICE[id] else Color(.50, .50, .47))
func _pick(id: String, use: Callable) -> void: ## what you own you take; what you do not, you look at first
	if G.own(id): want = ""; use.call()
	else: want = id
	_all()

const TOLD := {"scope": "Three times magnification and a fine crosshair. Fits the carbine, SMG, shotgun and machine gun.", "suppressor": "Cuts how far a shot carries to under a third. Fits the carbine and the sidearm.", "foregrip": "Takes a quarter off the recoil of the carbine.", "plates": "Ceramic front and back. Stops half of every hit, and weighs eleven kilos."}
func _name(id: String) -> String:
	if G.WEAPONS.has(id): return G.WEAPONS[id].name
	if G.GEAR.has(id): return G.GEAR[id][0]
	if id == "plates": return G.ARMOUR[2][0]
	for s in G.ATTACH: for o in G.ATTACH[s]: if o[0] == id: return o[1]
	return id
func _bought() -> void: ## straight into your hands
	var id := want; if not G.buy(id): Snd.play("ui_bad", -4, 1, "UI"); return
	want = ""; Snd.play("coins", -3, 1, "UI")
	if id in G.PRIMARIES: G.loadout.primary = id
	elif id in G.SIDES: G.loadout.side = id
	elif id == "axe": G.loadout.axe = true
	elif id == "plates": G.loadout.armour = 2
	elif id in ["frag", "mine"]: G.loadout.gear[id] = 1
	else:
		var w: String = "pistol" if tab == "pistol" else G.loadout.primary
		for s in G.ALLOWED[w]: for o in G.ATTACH[s]: if o[0] == id: G.loadout.att[w][s] = id
	G.save(); _all()

func l_side() -> String: return G.loadout.side
func _show() -> void:
	if shown: shown.queue_free()
	var id: String = want if want in G.PRIMARIES else G.loadout.primary
	if tab == "pistol": id = want if want in G.SIDES else l_side()
	if tab == "gear": id = show_id if G.GEAR.has(show_id) else "medkit"
	if tab == "protect": id = "axe" if show_id == "axe" else "rebreather"
	if G.WEAPONS.has(id): shown = WeaponModel.create(id, _worn(id))
	else: shown = LevelLoader.fetch({"mags_c": "ammobox", "shells": "ammobox", "mags_p": "ammobox", "mags_s": "ammobox", "mags_m": "ammobox", "belt": "beltbox", "chem": "chemlight"}.get(id, id)).instantiate()
	pivot.add_child(shown); var ab := AABB(); var first := true
	for m in shown.find_children("*", "MeshInstance3D", true, false): var b: AABB = shown.global_transform.affine_inverse() * m.global_transform * m.get_aabb(); ab = b if first else ab.merge(b); first = false
	var k := .80 / maxf(ab.size.length(), .01); shown.scale = Vector3.ONE * k; shown.position = -ab.get_center() * k; if spin > 0: pivot.rotation.y = 1.15

## The gun as it would look with what is being looked at.
func _worn(id: String) -> Dictionary:
	var a: Dictionary = G.loadout.att.get(id, {}).duplicate()
	for s in G.ALLOWED.get(id, []): for o in G.ATTACH[s]: if o[0] == want: a[s] = want
	return a

func _right() -> void:
	_clear(right); cash.text = Salvage.money(G.progress.cash); var l: Dictionary = G.loadout; var w := G.weight(); wbar.value = w; wlab.text = "%.1f / %.0f kg" % [w, G.cap()]; var over := w > G.cap(); wlab.add_theme_color_override("font_color", Color(1, .35, .25) if over else UI.TXT); done.disabled = over; done.text = "TOO HEAVY" if over else "CONFIRM LOADOUT"
	var f := StyleBoxFlat.new(); f.bg_color = Color(1, .3, .2) if over else UI.LINE; wbar.add_theme_stylebox_override("fill", f)
	var id: String = (want if want in G.PRIMARIES else l.primary) if tab != "pistol" else (want if want in G.SIDES else l_side())
	if tab in ["primary", "pistol"]:
		var d: Dictionary = G.WEAPONS[id]; UI.label(right, d.name.to_upper(), 34, UI.LINE, true); var r := UI.rich(right, d.desc); r.custom_minimum_size.y = 80
		if d.has("side"): UI.bar(right, "Damage", d.dmg / 160.0); UI.bar(right, "Speed", clampf(.42 / d.dur, 0, 1)); UI.bar(right, "Stopping power", clampf(d.stag / 1.0, .05, 1)); UI.bar(right, "Reach", d.reach / 3.0); UI.bar(right, "Charge time", float(d.get("charge", .45)) / 1.2, Color(.95, .7, .25)); UI.bar(right, "Breath it costs", d.wind / 30.0, Color(.95, .3, .2)); UI.rich(right, "[b]Click[/b] for a quick swing. [b]Hold[/b] until the arc closes, then let go for a charged one.\n[b]Aim[/b] guards.  [b]%s[/b] shoves.\nIt takes the place of the pistol, so you will have nothing to fire on a rope." % G.key("melee"), 21)
		elif d.has("dmg"):
			var a: Dictionary = _worn(id); var sup: bool = a.get("muzzle") == "suppressor"; UI.bar(right, "Damage", d.dmg * d.pellets / 160.0); UI.bar(right, "Fire rate", d.rpm / 700.0); UI.bar(right, "Accuracy", clampf(1.0 - d.spread / 4.0 + (.12 if a.get("optic", "none") != "none" else 0.0), 0, 1)); UI.bar(right, "Control", clampf(1.0 - d.recoil * (.72 if a.get("under") == "foregrip" else 1.0) / 3.6, 0, 1)); UI.bar(right, "Loudness", d.noise * (.30 if sup else 1.0) / 90.0, Color(.95, .3, .2)); UI.label(right, "Heard from about %d m" % int(d.noise * (.30 if sup else 1.0)), 20, Color(UI.TXT, .7)); UI.label(right, "Magazine: %d" % d.mag, 20, Color(UI.TXT, .7))
		else: UI.bar(right, "Protection", 1.0); UI.bar(right, "Mobility", .25)
	elif tab == "gear":
		var info := {"mags_c": "30 rounds each. Magazines are changed whole, so count your shots.", "shells": "Loose 12-gauge, thumbed in one at a time. You can fire partway through a reload.", "mags_p": "15 rounds each.", "mags_s": "40 quiet rounds each.", "mags_m": "10 rounds each. Make them count.", "belt": "A hundred rounds, and it weighs like it. Loading takes six seconds.", "frag": "3.4 seconds after the pin. Clears a pack, wakes the level, and shakes loose whatever is above it. Mind your own ears.", "mine": "Put it down, walk away. Locks up whatever steps on it for six seconds, three times over. Press F to take it back.", "medkit": "Closes wounds. Takes three seconds of holding still.", "flare": "Burns for 55 seconds. Never light one near methane.", "chem": "Faint green light. Drop them to mark the way back.", "noisemaker": "Screams for ten seconds. They will go to it instead of you.", "charge": "Takes a bulkhead off its hinges, and wakes up everything on the level.", "battery": "Refills torch and night vision."}
		var sid := show_id if G.GEAR.has(show_id) else "medkit"; UI.label(right, G.GEAR[sid][0].to_upper(), 34, UI.LINE, true); UI.rich(right, info[sid]); UI.label(right, "%.2f kg each" % G.GEAR[sid][1], 20, Color(UI.TXT, .7))
	elif show_id == "axe": UI.label(right, "MINER'S PICK", 34, UI.LINE, true); UI.rich(right, G.WEAPONS.axe.desc + "\n\n[b]3[/b] takes it in hand. It works in water, and it never runs dry."); UI.label(right, "3.10 kg", 20, Color(UI.TXT, .7))
	else:
		UI.label(right, "PROTECTION", 34, UI.LINE, true); UI.rich(right, "Plates cut damage by %d%%.\n\nThe [b]rebreather[/b] is the only way through dead air. Below 600 metres there is always dead air.\n\n[b]Night vision[/b] shows you the whole tunnel, sixty metres of it, gives off no light and draws little more than the torch." % int(G.ARMOUR[int(l.armour)][2] * 100))
	if want != "":
		if TOLD.has(want): UI.label(right, _name(want).to_upper(), 27, UI.LINE, true); UI.rich(right, TOLD[want])
		var can: bool = G.progress.cash >= G.PRICE[want]; var b := UI.button(right, "BUY  %s     %s" % [_name(want).to_upper(), Salvage.money(G.PRICE[want])], _bought); b.disabled = not can; b.add_theme_font_override("font", G.font_b); b.add_theme_font_size_override("font_size", 25)
		UI.label(right, "Yours for good. Okafor keeps it filled." if can and want in ["frag", "mine"] else "Yours for good." if can else "%s short. Bring salvage up and sell it to Okafor." % Salvage.money(int(G.PRICE[want]) - int(G.progress.cash)), 20, Color(UI.TXT, .7) if can else Color(1, .55, .4))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; right.add_child(sp); var drop := clampf(w / G.cap(), .3, 1.15); UI.bar(right, "Speed", clampf(1.12 - drop * .34, 0, 1)); UI.bar(right, "Footsteps", clampf((.8 + drop * .35) / 1.3, 0, 1), Color(.95, .3, .2))
	if not l.rebreather: UI.label(right, "Warning: no rebreather packed", 20, Color(1, .45, .3), true)
