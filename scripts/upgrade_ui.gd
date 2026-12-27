class_name UpgradeUI
extends CanvasLayer
## The fitting station: permanent work on the operator, paid for with salvage money.

signal closed
var root: Control
var row: HBoxContainer
var cash: Label
var counted := 0.0

func _ready() -> void:
	layer = 20; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.theme = UI.theme(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root); counted = G.progress.cash
	var bg := ColorRect.new(); bg.color = Color(.015, .018, .02, .92); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	UI.label(root, "FITTING STATION", 44, UI.LINE, true).position = Vector2(48, 28); UI.label(root, "Permanent. It goes down with you on every mission.", 21, Color(UI.TXT, .7)).position = Vector2(372, 46)
	cash = UI.label(root, "", 34, UI.LINE, true); cash.set_anchors_preset(Control.PRESET_TOP_RIGHT); cash.offset_left = -470; cash.offset_right = -40; cash.offset_top = 34; cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row = HBoxContainer.new(); row.set_anchors_preset(Control.PRESET_FULL_RECT); row.offset_left = 48; row.offset_right = -40; row.offset_top = 104; row.offset_bottom = -110; row.add_theme_constant_override("separation", 14); root.add_child(row)
	var ft := HBoxContainer.new(); ft.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); ft.offset_left = 48; ft.offset_top = -84; ft.offset_bottom = -34; root.add_child(ft); UI.button(ft, "LEAVE", _close, 220)
	_all()

func _unhandled_input(e: InputEvent) -> void: if e.is_action_pressed("pause"): get_viewport().set_input_as_handled(); _close()
func _process(dt: float) -> void: counted = move_toward(counted, G.progress.cash, dt * maxf(300.0, absf(G.progress.cash - counted) * 4.0)); cash.text = Salvage.money(int(roundf(counted)))
func _close() -> void: closed.emit(); queue_free()

func _all() -> void:
	for c in row.get_children(): row.remove_child(c); c.queue_free()
	for k in G.UPGRADES:
		var u: Dictionary = G.UPGRADES[k]; var n := G.up(k); var top: int = u.cost.size(); var pc := PanelContainer.new(); pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pc.custom_minimum_size.x = 10; row.add_child(pc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); pc.add_child(v)
		UI.label(v, u.name.to_upper(), 29, UI.LINE, true); var w := UI.label(v, u.what, 20, Color(UI.TXT, .7)); w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; w.custom_minimum_size.y = 52
		var pips := HBoxContainer.new(); pips.add_theme_constant_override("separation", 6); v.add_child(pips)
		for i in top: var p := ColorRect.new(); p.color = UI.LINE if i < n else Color(.20, .23, .23); p.custom_minimum_size = Vector2(0, 9); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pips.add_child(p)
		UI.rich(v, u.text, 21).size_flags_vertical = Control.SIZE_EXPAND_FILL
		UI.label(v, "NOW", 18, Color(UI.TXT, .55), true); _wrap(UI.label(v, u.now[n], 24, Color.WHITE, true))
		if n < top:
			UI.label(v, "NEXT", 18, Color(UI.TXT, .55), true); _wrap(UI.label(v, u.now[n + 1], 24, UI.LINE, true))
			var b := UI.button(v, "FIT     %s" % Salvage.money(u.cost[n]), func(): _fit(k)); b.disabled = G.progress.cash < u.cost[n]; b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_font_override("font", G.font_b); b.add_theme_font_size_override("font_size", 25)
		else: UI.label(v, "FULLY FITTED", 24, Color(.55, .9, .6), true)

func _wrap(l: Label) -> void: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.y = 60; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP

func _fit(k: String) -> void:
	if not G.upgrade(k): Snd.play("ui_bad", -4, 1, "UI"); return
	Snd.play("heal", -5, 1, "UI"); if is_instance_valid(G.player): G.player.hp = G.max_hp(); G.player.heft()
	_all()
