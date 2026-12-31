class_name HUD
extends CanvasLayer
## Everything drawn over the world: status, prompts, objectives, subtitles and the lens/post effect.

var player: Player
var dirty := true
var pp := ColorRect.new()
var pm: ShaderMaterial
var root := Control.new()
var l_obj := RichTextLabel.new()
var l_sub := RichTextLabel.new()
var l_prompt := Label.new()
var l_toast := Label.new()
var l_ammo := Label.new()
var l_ammo2 := Label.new()
var l_gear := Label.new()
var l_card := RichTextLabel.new()
var canvas := Control.new()
var hold := 0.0
var done_flash := 0.0
var pain := 0.0
var hurt_dir := []
var queue: Array = []
var sub_t := 0.0
var toast_t := 0.0
var obj_t := 0.0
var fade := 0.0
var fade_to := 0.0
var fade_v := 1.0
var hint := ""
var markers: Array = []
var charge := 0.0         ## 0..1, how far a melee blow is drawn back
var pins := {}            ## packs left lying about: key -> [position, text]
var bar := {}
var wet := 0.0
var burn := 0.0           ## 0..1, something is steadily killing you: bad air, cold, drowning
var scope := 0.0          ## 0..1, looking through a telescopic sight
var scope_off := Vector2.ZERO
var scope_x := 3
var voice: AudioStreamPlayer

const C := Color(.86, .88, .84)
const AMBER := Color(1, .72, .30)

func lab(l: Control, sz: int, a: Array, off: Array, bold := false, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	root.add_child(l); l.anchor_left = a[0]; l.anchor_top = a[1]; l.anchor_right = a[2]; l.anchor_bottom = a[3]; l.offset_left = off[0]; l.offset_top = off[1]; l.offset_right = off[2]; l.offset_bottom = off[3]; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; var f: Font = G.font_b if bold else G.font
	if l is Label: l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", C); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .8)); l.horizontal_alignment = al
	else: l.bbcode_enabled = true; l.scroll_active = false; l.add_theme_font_override("normal_font", f); l.add_theme_font_override("bold_font", G.font_b); l.add_theme_font_size_override("normal_font_size", sz); l.add_theme_font_size_override("bold_font_size", sz); l.add_theme_color_override("default_color", C); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .85))

func _ready() -> void:
	layer = 5; pm = ShaderMaterial.new(); pm.shader = load("res://shaders/post.gdshader"); pp.material = pm; pp.set_anchors_preset(Control.PRESET_FULL_RECT); pp.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(pp)
	root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); canvas.set_anchors_preset(Control.PRESET_FULL_RECT); canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(canvas); canvas.draw.connect(_draw_c)
	lab(l_obj, 24, [0, 0, 0, 0], [44, 38, 520, 260]); lab(l_sub, 27, [.5, 1, .5, 1], [-520, -190, 520, -84]); lab(l_prompt, 25, [.5, .5, .5, .5], [-500, 66, 500, 100], true, HORIZONTAL_ALIGNMENT_CENTER); lab(l_toast, 22, [.5, .5, .5, .5], [-500, 176, 500, 208], true, HORIZONTAL_ALIGNMENT_CENTER)
	lab(l_ammo, 46, [1, 1, 1, 1], [-330, -112, -44, -56], true, HORIZONTAL_ALIGNMENT_RIGHT); lab(l_ammo2, 20, [1, 1, 1, 1], [-430, -62, -44, -34], false, HORIZONTAL_ALIGNMENT_RIGHT); lab(l_gear, 18, [1, 1, 1, 1], [-900, -148, -44, -116], false, HORIZONTAL_ALIGNMENT_RIGHT)
	lab(l_card, 25, [1, 0, 1, 0], [-470, 40, -44, 400]); fade = 1.0; fade_to = 0.0; l_toast.add_theme_color_override("font_color", AMBER)

func objective(title: String, lines := "") -> void: l_obj.text = "[color=#ffb84d][b]%s[/b][/color]\n%s" % [title.to_upper(), lines]; obj_t = 0.0; Snd.play("ui_ok", -6, 1, "UI")
func card(t: String) -> void: l_card.text = t
func toast(t: String) -> void: l_toast.text = t; toast_t = 2.6
func say(who: String, text: String, dur := 0.0) -> void: queue.append([who, text, dur if dur > 0 else 1.6 + text.length() * .052])
func clear_say() -> void: queue.clear(); sub_t = 0; l_sub.text = ""
func busy() -> bool: return sub_t > 0 or queue.size() > 0
func fade_out(t := 1.0) -> void: fade_to = 1.0; fade_v = 1.0 / t
func fade_in(t := 1.0) -> void: fade_to = 0.0; fade_v = 1.0 / t
func prompt(t: String, h: float, bad := false) -> void: l_prompt.text = t; hold = h; l_prompt.modulate = Color(1, .55, .45) if bad else Color.WHITE
func hurt_from(p: Vector3, blocked: bool) -> void: hurt_dir.append([p, 1.0, blocked]); if not blocked: pain = 1.0

func harm() -> void: burn = minf(1.0, burn + .16)
func post(stress: float, nvg: bool, mask: bool, o2: float) -> void:
	burn = move_toward(burn, 0.0, get_process_delta_time() * 1.3); pm.set_shader_parameter("burn", burn); pm.set_shader_parameter("stress", smoothstep(.35, 1.0, stress)); pm.set_shader_parameter("hurt", maxf(pain * .8, clampf((38.0 - player.hp) / 60.0, 0, .55))); pm.set_shader_parameter("nvg", 1.0 if nvg else 0.0); pm.set_shader_parameter("mask", 1.0 if mask else 0.0); pm.set_shader_parameter("o2", clampf((65.0 - o2) / 65.0, 0, 1)); pm.set_shader_parameter("black", fade)

func _process(dt: float) -> void:
	fade = move_toward(fade, fade_to, dt * fade_v); pain = move_toward(pain, 0, dt * 1.4); toast_t -= dt; l_toast.modulate.a = clampf(toast_t * 2.0, 0, 1); pm.set_shader_parameter("black", fade); root.modulate.a = 1.0 - fade * .0
	if sub_t > 0:
		sub_t -= dt; if sub_t <= 0: l_sub.text = ""; Snd.play("radio_out", -12, 1, "UI")
	elif queue.size() > 0:
		var q: Array = queue.pop_front(); sub_t = q[2]; l_sub.text = "[center][color=#ffb84d]%s[/color]  %s[/center]" % [q[0].to_upper(), q[1]] if G.settings.subs else ""; Snd.play("radio_in", -10, 1, "UI"); if is_instance_valid(voice): voice.queue_free()
		voice = Snd.play("voice" + str(randi() % 4), -17, .82 if q[0] in ["Vance", "Okafor"] else 1.12, "UI")
	if player and not player.no_weapons and player.slots.size() > 0:
		var id := player.wid(); var w: Dictionary = G.WEAPONS[id]; var n: int = player.inv.get(w.ammo, 0); l_ammo.text = str(player.ammo[id]) if not w.has("melee") else ""; l_ammo.modulate = Color(1, .45, .35) if player.ammo[id] <= w.mag * .25 else Color.WHITE
		l_ammo2.text = "%s   %d %s" % [w.name.to_upper(), n * (4 if id == "shotgun" else 1) + int(player.inv.get("loose", 0)) * int(id == "shotgun"), w.ammo_name] if not w.has("melee") else w.name.to_upper()
		l_gear.text = "%s KIT %d   %s NOISE %d   %s FLARE %d   %s CHEM %d   CHARGE %d" % [G.key("medkit"), player.inv.medkit, G.key("noisemaker"), player.inv.noisemaker, G.key("flare"), player.inv.flare, G.key("chem"), player.inv.chem, player.inv.charge]
		for q in ["frag", "mine"]: if player.inv.get(q, 0) > 0: l_gear.text += "   %s %s %d" % [G.key(q), q.to_upper(), player.inv[q]]
	else: l_ammo.text = ""; l_ammo2.text = ""; l_gear.text = ""
	for h in hurt_dir: h[1] -= dt * 1.1
	hurt_dir = hurt_dir.filter(func(h): return h[1] > 0); canvas.queue_redraw()

func _bar(x: float, y: float, w: float, v: float, col: Color, name_: String) -> void:
	canvas.draw_rect(Rect2(x, y, w, 5), Color(0, 0, 0, .55)); canvas.draw_rect(Rect2(x, y, w * clampf(v, 0, 1), 5), col); canvas.draw_string(G.font, Vector2(x, y - 6), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(C, .8))

## The view through the glass: black all round, a fine bright crosshair with range marks.
func _scope(s: Vector2, c: Vector2) -> void:
	var r := s.y * .455; var o := c + scope_off.limit_length(s.y * .03); var w := s.length(); var k := scope
	canvas.draw_arc(o, r + w * .5, 0, TAU, 128, Color(0, 0, 0, k), w, true)
	for i in 7: canvas.draw_arc(o, r - 3.0 - i * 6.0, 0, TAU, 96, Color(0, 0, 0, k * (.62 - i * .085)), 6.5, true) # soft edge of the eyepiece
	canvas.draw_arc(o, r, 0, TAU, 128, Color(.10, .11, .12, k), 3.0, true)
	var dk := Color(0, 0, 0, .75 * k); var lt := Color(.93, .95, .90, .92 * k); var red := Color(1, .22, .12, k); var gap := 13.0; var inner := r * .52
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		canvas.draw_line(c + d * gap, c + d * inner, dk, 4.0); canvas.draw_line(c + d * gap, c + d * inner, lt, 1.6)          # fine near the middle
		canvas.draw_line(c + d * inner, c + d * (r - 2.0), dk, 9.0); canvas.draw_line(c + d * inner, c + d * (r - 2.0), lt, 5.0) # heavy posts outside
		for i in range(1, 6): var p: Vector2 = c + d * (gap + i * (inner - gap) / 6.0); var n: Vector2 = Vector2(-d.y, d.x) * (7.0 if i % 2 == 0 else 4.5); canvas.draw_line(p - n, p + n, dk, 4.0); canvas.draw_line(p - n, p + n, lt, 1.6)
	canvas.draw_circle(c, 4.2, dk); canvas.draw_circle(c, 2.7, red); canvas.draw_string(G.mono, o + Vector2(r * .52, r * .62), "%dx" % scope_x, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(lt, .5 * k))

## The pack: a box for each slot, filled as it fills, and what it would fetch.
func _pack(s: Vector2) -> void:
	var n := G.space(); var x := s.x - 44.0 - n * 23.0; var y := s.y - 186.0; var i := 0; var l := player.pack
	for q in l:
		var k := Salvage.slots(q[0]); canvas.draw_rect(Rect2(x + i * 23.0 + 3.0, y, k * 23.0 - 5.0, 15), AMBER if k == 1 else Color(1, .55, .22)); i += k
	while i < n: canvas.draw_rect(Rect2(x + i * 23.0 + 3.0, y, 18, 15), Color(0, 0, 0, .5)); canvas.draw_rect(Rect2(x + i * 23.0 + 3.0, y, 18, 15), Color(C, .35), false, 1.0); i += 1
	canvas.draw_string(G.font, Vector2(x - 300, y + 14), "SALVAGE   %s" % Salvage.money(Salvage.worth(l)) if l.size() else "SALVAGE", HORIZONTAL_ALIGNMENT_RIGHT, 292, 19, Color(C, .85))

func _squad(s: Vector2) -> void: ## who is where, in their own colours
	var y := 210.0
	for id in Net.mates:
		var m: Squadmate = Net.mates[id]
		if not is_instance_valid(m) or m.op == null: continue
		var col := Appearance.accent_colour(m.op.look); var st := "AWAY" if not m.here else "OUT" if m.flags & 256 else "DOWN" if m.down else "%dm" % int(m.global_position.distance_to(player.global_position))
		canvas.draw_rect(Rect2(46, y - 15, 5, 26), col); canvas.draw_string(G.font_b, Vector2(60, y), "%s   %s" % [m.card.name, st], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1, .4, .3) if m.hp <= 0 else C); canvas.draw_rect(Rect2(60, y + 6, 120, 4), Color(0, 0, 0, .55)); canvas.draw_rect(Rect2(60, y + 6, 1.2 * clampf(m.hp, 0, 100), 4), col); y += 40.0
		if m.down and not m.flags & 256 and not player.cam.is_position_behind(m.global_position): # a cry for help you can see through rock
			var p := player.cam.unproject_position(m.global_position + Vector3.UP * .8) * (s / Vector2(player.get_viewport().get_visible_rect().size)); p = p.clamp(Vector2(70, 110), s - Vector2(70, 170)); canvas.draw_arc(p, 14, 0, TAU, 24, Color(1, .3, .2), 3, true); canvas.draw_string(G.font_b, p + Vector2(-80, -22), "HELP %s" % m.card.name, HORIZONTAL_ALIGNMENT_CENTER, 160, 21, Color(1, .4, .3))

func _draw_c() -> void:
	if player == null: return
	var s := canvas.size; var c := s * .5; wet = move_toward(wet, 1.0 if player.under else 0.0, get_process_delta_time() * 5.0)
	if wet > 0.0: canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(.015, .075, .062, .50 * wet))
	if scope > .01 and not player.no_weapons: _scope(s, c)
	done_flash = move_toward(done_flash, 0.0, get_process_delta_time() * 2.2)
	if l_prompt.text != "": # dark plate so prompts read on any background, night vision included
		var tw := G.font_b.get_string_size(l_prompt.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 44.0; canvas.draw_rect(Rect2(c.x - tw * .5, c.y + 64, tw, 40), Color(0, 0, 0, .62))
	if hold > 0.0 or done_flash > 0.0:
		var v := 1.0 if done_flash > 0.0 and hold <= 0.0 else clampf(hold, 0, 1); var fade_a := 1.0 if hold > 0.0 else done_flash; var col := AMBER.lerp(Color(.45, 1, .55), 1.0 if hold <= 0.0 else 0.0); col.a = fade_a
		canvas.draw_arc(c, 34, 0, TAU, 56, Color(0, 0, 0, .55 * fade_a), 11, true); canvas.draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * v, 56, col, 7, true)
		var bw := 340.0; var bx := c.x - bw * .5; var by := c.y + 112.0; canvas.draw_rect(Rect2(bx - 5, by - 5, bw + 10, 54), Color(0, 0, 0, .66)); canvas.draw_rect(Rect2(bx, by, bw * v, 14), col); canvas.draw_rect(Rect2(bx - 5, by - 5, bw + 10, 24), Color(1, 1, 1, .35 * fade_a), false, 1.5)
		canvas.draw_string(G.font_b, Vector2(bx, by + 42), "DONE" if hold <= 0.0 else "%d%%" % int(v * 100.0), HORIZONTAL_ALIGNMENT_CENTER, bw, 24, Color(1, 1, 1, fade_a))
	if scope < .01 and player.ads < .5 and player.shield_up < .5 and not player.no_weapons or player.focus: canvas.draw_circle(c, 2.0, Color(1, 1, 1, .55))
	if charge > .08: var full := charge >= .97; canvas.draw_arc(c, 17, PI / 2 - PI * charge, PI / 2 + PI * charge, 40, Color(1, .62, .18, .95) if full else Color(1, 1, 1, .6), 3.0 if full else 2.0, true)
	for m in markers + pins.values():
		var cam := player.cam; if cam.is_position_behind(m[0]) or cam.global_position.distance_to(m[0]) < .3: continue
		var p := cam.unproject_position(m[0]) * (s / Vector2(player.get_viewport().get_visible_rect().size)); p = p.clamp(Vector2(70, 110), s - Vector2(70, 170)); var a := .85; canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(8, 0), p + Vector2(0, 9), p + Vector2(-8, 0)]), Color(AMBER, a * .9)); canvas.draw_string(G.font_b, p + Vector2(-60, -16), "%s %dm" % [m[1], int(cam.global_position.distance_to(m[0]))], HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(AMBER, a))
	for h in hurt_dir:
		var d: Vector3 = player.global_transform.affine_inverse() * (h[0] as Vector3); var a := atan2(d.x, -d.z) - PI / 2; canvas.draw_arc(c, 120, a - .28, a + .28, 20, Color(.6, .8, 1, h[1] * .7) if h[2] else Color(.9, .1, .05, h[1] * .8), 9, true)
	if Net.on: _squad(s)
	if player.down:
		var m := "SQUADMATES CAN GET YOU UP   0:%02d" % int(ceil(player.bleed)) if not player.gone else "OUT UNTIL THE NEXT CHECKPOINT"; if player.can_rise(): m = "HOLD  [%s]  TO GET UP      0:%02d" % [G.key("use"), int(ceil(player.bleed))]; canvas.draw_rect(Rect2(c.x - 170, s.y * .40 + 62, 340, 10), Color(0, 0, 0, .6)); canvas.draw_rect(Rect2(c.x - 170, s.y * .40 + 62, 340 * clampf(player.rise / 2.4, 0, 1), 10), AMBER)
		canvas.draw_string(G.font_b, Vector2(0, s.y * .40), "YOU ARE DOWN" if not player.gone else "WATCHING", HORIZONTAL_ALIGNMENT_CENTER, s.x, 60, Color(.95, .25, .15)); canvas.draw_string(G.font_b, Vector2(0, s.y * .40 + 44), m, HORIZONTAL_ALIGNMENT_CENTER, s.x, 28, C); return
	if G.level is Mission and player.slots.size() > 0: _pack(s)
	if player.no_weapons and player.hp > G.max_hp() - .1 and not G.level is Tutorial: return
	var x := 46.0; var y := s.y - 58.0
	_bar(x, y, 190, player.hp / G.max_hp(), Color(.80, .84, .78) if player.hp > 40 else Color(.95, .25, .18), "VITALS"); _bar(x + 210, y, 90, player.battery / 100.0, Color(.65, .75, .85) if player.battery > 20 else Color(.95, .4, .2), "BATTERY")
	# noise ring: what the creatures hear right now
	var n: float = clampf(player.noise_level / 30.0, 0, 1); canvas.draw_string(G.font, Vector2(x, y - 44), "NOISE", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(C, .8))
	for i in 16: var on := n * 16.0 > i; canvas.draw_rect(Rect2(x + 58 + i * 8.4, y - 56, 5, 13), (Color(.55, .85, .6) if i < 5 else AMBER if i < 10 else Color(.95, .25, .15)) if on else Color(0, 0, 0, .5))
	var yy := y - 96.0
	if player.mask_on or player.mask_air < 99: _bar(x, yy, 190, player.mask_air / 100.0, Color(.5, .8, .9), "REBREATHER"); yy -= 34
	if player.o2 < 99: _bar(x, yy, 190, player.o2 / 100.0, Color(.95, .5, .2) if player.in_low_o2 else Color(.55, .85, 1), "OXYGEN LOW" if player.in_low_o2 else "BREATH"); yy -= 34
	if player.chill > 4: _bar(x, yy, 190, player.chill / 100.0, Color(.55, .80, 1) if player.chill < 75 or fmod(player.stats.time, .8) < .45 else Color(1, 1, 1), "COLD" if player.chill < 100 else "FREEZING  -  GET DRY"); yy -= 34
	if player.shield_node and player.shield_hp > 0: _bar(x, yy, 190, player.shield_hp / 100.0, Color(.6, .65, .75), "SHIELD"); yy -= 34
	if player.wind < 99: _bar(x, yy, 190, player.wind / 100.0, Color(.82, .80, .62) if player.wind > 25 else Color(.95, .4, .2), "WIND"); yy -= 34
	if player.stress > .35 and not (G.level and G.level.get("mind")): _bar(x, yy, 190, player.stress, Color(.8, .3, .25), "STRESS")
	if player.in_gas and fmod(player.stats.time, .9) < .5: canvas.draw_string(G.font_b, Vector2(0, 120), "METHANE  -  DO NOT FIRE", HORIZONTAL_ALIGNMENT_CENTER, s.x, 34, Color(1, .3, .15))
	var by := 74.0
	for k in bar: var b: Array = bar[k]; canvas.draw_string(G.font_b, Vector2(0, by), b[0], HORIZONTAL_ALIGNMENT_CENTER, s.x, 26, C); canvas.draw_rect(Rect2(c.x - 210, by + 12, 420, 7), Color(0, 0, 0, .6)); canvas.draw_rect(Rect2(c.x - 210, by + 12, 420 * clampf(b[1], 0, 1), 7), b[2] if b.size() > 2 else AMBER); by += 52.0
