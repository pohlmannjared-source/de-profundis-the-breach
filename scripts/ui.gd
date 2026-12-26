class_name UI
extends Object
## Shared look for menus.

const BG := Color(.035, .042, .045, .94)
const LINE := Color(1, .72, .30)
const TXT := Color(.86, .88, .84)

static func theme() -> Theme:
	var t := Theme.new(); t.default_font = G.font; t.default_font_size = 23
	var n := StyleBoxFlat.new(); n.bg_color = Color(.09, .105, .11, .95); n.border_color = Color(.24, .27, .27); n.border_width_left = 3; n.content_margin_left = 18; n.content_margin_right = 18; n.content_margin_top = 7; n.content_margin_bottom = 7
	var h: StyleBoxFlat = n.duplicate(); h.bg_color = Color(.17, .19, .19, 1); h.border_color = LINE
	var p: StyleBoxFlat = n.duplicate(); p.bg_color = LINE; p.border_color = Color(1, .9, .6)
	var d: StyleBoxFlat = n.duplicate(); d.bg_color = Color(.06, .065, .07, .7); d.border_color = Color(.14, .15, .15)
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, n); t.set_stylebox("hover", c, h); t.set_stylebox("pressed", c, p); t.set_stylebox("focus", c, h); t.set_stylebox("disabled", c, d); t.set_stylebox("hover_pressed", c, p)
		t.set_color("font_color", c, TXT); t.set_color("font_hover_color", c, Color.WHITE); t.set_color("font_pressed_color", c, Color(.05, .05, .05)); t.set_color("font_hover_pressed_color", c, Color(.05, .05, .05)); t.set_color("font_disabled_color", c, Color(.4, .42, .42)); t.set_color("font_focus_color", c, Color.WHITE)
	var pn := StyleBoxFlat.new(); pn.bg_color = BG; pn.content_margin_left = 26; pn.content_margin_right = 26; pn.content_margin_top = 22; pn.content_margin_bottom = 22; pn.border_color = Color(.22, .25, .25); pn.border_width_top = 2
	t.set_stylebox("panel", "PanelContainer", pn); t.set_color("font_color", "Label", TXT); t.set_color("default_color", "RichTextLabel", TXT); t.set_font("bold_font", "RichTextLabel", G.font_b); t.set_font("normal_font", "RichTextLabel", G.font)
	return t

static func label(p: Node, s: String, sz := 23, col := TXT, bold := false) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col); if bold: l.add_theme_font_override("font", G.font_b)
	p.add_child(l); return l

static func button(p: Node, s: String, cb: Callable, w := 0.0) -> Button:
	var b := Button.new(); b.text = s; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = w; b.pressed.connect(func(): Snd.play("ui_ok", -6, 1, "UI"); cb.call()); b.mouse_entered.connect(func(): Snd.play("ui", -10, 1, "UI")); p.add_child(b); return b

static func rich(p: Node, s: String, sz := 22) -> RichTextLabel:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.scroll_active = false; r.text = s; r.add_theme_font_size_override("normal_font_size", sz); r.add_theme_font_size_override("bold_font_size", sz); p.add_child(r); return r

static func bar(p: Node, name_: String, v: float, col := LINE) -> ProgressBar:
	var h := HBoxContainer.new(); p.add_child(h); var l := label(h, name_, 19, Color(TXT, .8)); l.custom_minimum_size.x = 120; var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.value = v; b.custom_minimum_size = Vector2(200, 7); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := StyleBoxFlat.new(); f.bg_color = col; var g := StyleBoxFlat.new(); g.bg_color = Color(.12, .14, .14); b.add_theme_stylebox_override("fill", f); b.add_theme_stylebox_override("background", g); h.add_child(b); return b
