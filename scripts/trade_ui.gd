class_name TradeUI
extends CanvasLayer
## Okafor's counter: what you brought up, what he gives for it.

signal closed
var root: Control
var list: VBoxContainer
var right: VBoxContainer
var cash: Label
var vp := SubViewport.new()
var pivot := Node3D.new()
var shown: Node3D
var at := 0
var shown_k := ""
var counted := 0.0
var line := ""

func _ready() -> void:
	layer = 20; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root); counted = G.progress.cash
	var bg := ColorRect.new(); bg.color = Color(.015, .018, .02, .90); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	var mid := SubViewportContainer.new(); mid.stretch = true; mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.offset_left = 500; mid.offset_right = -470; mid.offset_top = 90; mid.offset_bottom = -110; root.add_child(mid); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; mid.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .8); e.ambient_light_energy = .30; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.2; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var cam := Camera3D.new(); cam.fov = 28; vp.add_child(cam); cam.look_at_from_position(Vector3(0, .85, 1.75), Vector3.ZERO); vp.add_child(pivot)
	for l in [[Vector3(-1.6, 1.6, 1.4), Color(1, .90, .76), 4.0], [Vector3(1.8, .5, .6), Color(.6, .78, 1), 2.6], [Vector3(.2, 1.0, -1.8), Color(1, 1, 1), 4.0]]:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = 6; vp.add_child(o)
	UI.label(root, "OKAFOR'S COUNTER", 44, UI.LINE, true).position = Vector2(48, 28)
	cash = UI.label(root, "", 34, UI.LINE, true); cash.set_anchors_preset(Control.PRESET_TOP_RIGHT); cash.offset_left = -470; cash.offset_right = -40; cash.offset_top = 34; cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ls := ScrollContainer.new(); ls.set_anchors_preset(Control.PRESET_LEFT_WIDE); ls.offset_left = 48; ls.offset_top = 104; ls.offset_right = 500; ls.offset_bottom = -110; ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; root.add_child(ls); list = VBoxContainer.new(); list.custom_minimum_size.x = 430; list.add_theme_constant_override("separation", 7); ls.add_child(list)
	var pc := PanelContainer.new(); pc.set_anchors_preset(Control.PRESET_RIGHT_WIDE); pc.offset_left = -470; pc.offset_right = -40; pc.offset_top = 90; pc.offset_bottom = -110; root.add_child(pc); right = VBoxContainer.new(); right.add_theme_constant_override("separation", 12); pc.add_child(right)
	var ft := HBoxContainer.new(); ft.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); ft.offset_left = 48; ft.offset_top = -84; ft.offset_bottom = -34; root.add_child(ft); UI.button(ft, "LEAVE", _close, 220)
	line = "First time? Simple. Samples, parts and tapes: carry them out and I pay for them. What you don't carry out, the hole keeps." if G.progress.sold == 0 else ["Put it on the scale. Gently.", "What did you leave down there to make room for this?", "Lund's already asking what you've got."].pick_random()
	_all()

func _unhandled_input(e: InputEvent) -> void: if e.is_action_pressed("pause"): get_viewport().set_input_as_handled(); _close()
func _process(dt: float) -> void: pivot.rotation.y += dt * .5; counted = move_toward(counted, G.progress.cash, dt * maxf(300.0, absf(G.progress.cash - counted) * 4.0)); cash.text = Salvage.money(int(roundf(counted)))
func _close() -> void: closed.emit(); queue_free()
func _clear(n: Node) -> void: for c in n.get_children(): n.remove_child(c); c.queue_free()

func _all() -> void:
	var s: Array = G.progress.stash; at = clampi(at, 0, maxi(0, s.size() - 1)); _clear(list); _clear(right)
	for i in s.size():
		var b := UI.button(list, "%s     %s" % [Salvage.title(s[i][0]), Salvage.money(s[i][1])], func(): at = i; _all()); b.toggle_mode = true; b.button_pressed = i == at
	if s.is_empty():
		UI.rich(list, "Nothing on the counter.\n\nLook for tapes, rock cores, tissue samples, control boards, pump motors, seismic drums and black fossils on every level.\n\nYou have [b]%d slots[/b]. Heavy finds take two. The best of it lies where they sleep.\n\nIt is yours when the hoist reaches the surface. If you die, the pack stays where you fell." % G.space(), 23).custom_minimum_size.x = 420
	var k: String = s[at][0] if s.size() else ""
	if k != shown_k:
		shown_k = k; if shown: shown.queue_free(); shown = null
		if k != "":
			shown = LevelLoader.fetch(Salvage.KINDS[k][1]).instantiate(); pivot.add_child(shown); var ab := AABB(); var first := true
			for m in shown.find_children("*", "MeshInstance3D", true, false): var b: AABB = shown.global_transform.affine_inverse() * m.global_transform * m.get_aabb(); ab = b if first else ab.merge(b); first = false
			var z := .62 / maxf(ab.size.length(), .01); shown.scale = Vector3.ONE * z; shown.position = -ab.get_center() * z
	if k != "":
		UI.label(right, Salvage.title(k).to_upper(), 34, UI.LINE, true); UI.rich(right, "[color=#ffb84d]OKAFOR[/color]   " + Salvage.KINDS[k][5], 24); UI.label(right, "%s kg,  %s" % [Salvage.KINDS[k][3], "two slots" if Salvage.slots(k) > 1 else "one slot"], 20, Color(UI.TXT, .7))
		UI.button(right, "SELL     %s" % Salvage.money(s[at][1]), _sell).add_theme_font_size_override("font_size", 25)
		if s.size() > 1: UI.button(right, "SELL ALL %d     %s" % [s.size(), Salvage.money(Salvage.worth(s))], _sell_all).add_theme_font_size_override("font_size", 25)
	else: UI.rich(right, "[color=#ffb84d]OKAFOR[/color]   " + line, 24)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; right.add_child(sp); UI.rich(right, "[b]Weapons, attachments, plates:[/b] at the armoury bench behind you.\n[b]Work on yourself:[/b] at the fitting station in the med bay.", 21)

func _sell() -> void: G.sell(at); Snd.play("coins", -3, randf_range(.95, 1.05), "UI"); line = "Pleasure. Same again tomorrow."; _all()
func _sell_all() -> void:
	while G.progress.stash.size() > 0: G.sell(0)
	Snd.play("coins", -2, .9, "UI"); line = "Now go and spend it on something that keeps you alive."; _all()
