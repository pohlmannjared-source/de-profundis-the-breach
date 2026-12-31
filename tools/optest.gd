extends Node
# dev-only: drives the operator screen with real mouse clicks and typing
var u: OperatorUI
var bad := 0
func w(n := 3) -> void:
	for i in n: await get_tree().process_frame
func click(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = get_viewport().get_final_transform() * p; e.global_position = e.position; Input.parse_input_event(e); await w(2)
func btn(t: String, nth := 0) -> Button:
	var k := 0
	for b in u.root.find_children("*", "Button", true, false):
		if b.text == t and b.is_visible_in_tree():
			if k == nth: return b
			k += 1
	return null
func hit(t: String, nth := 0) -> void:
	var b := btn(t, nth)
	if b == null: ok(false, "no button " + t); return
	var r := b.get_global_rect(); if not get_viewport().get_visible_rect().encloses(r): ok(false, "off screen: %s %s" % [t, r])
	await click(r.get_center())
func ok(c: bool, m: String) -> void:
	print("ok   " if c else "BAD  ", m); if not c: bad += 1
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_window().size = Vector2i(1280, 720); await w(4); get_tree().paused = true; G.appearance = Appearance.clean({}); u = OperatorUI.new(); add_child(u); await w(8); print("view ", get_viewport().get_visible_rect().size)
	var b := u.a.duplicate(); var ks := ["helmet", "mask", "vest", "pack", "build"]
	for i in 5: await hit(">", i); ok(u.a[ks[i]] == (b[ks[i]] + 1) % Appearance.COUNT[ks[i]], "next " + ks[i])
	for i in 5: await hit("<", i); ok(u.a[ks[i]] == b[ks[i]], "back " + ks[i])
	await hit("COLOURS"); var sw := u.col.find_children("*", "GridContainer", true, false); ok(sw.size() == 3, "three palettes")
	for j in 3:
		var key: String = ["accent", "suit", "gear"][j]; var g: Node = u.col.find_children("*", "GridContainer", true, false)[j]; var c: Button = g.get_child(3); u.col.get_parent().ensure_control_visible(c); await w(3); await click(c.get_global_rect().get_center()); ok(u.a[key] == 3, "palette " + key)
	await hit(">"); ok(u.a.pattern == 1, "pattern")
	await hit("IDENTITY"); await hit("+10"); ok(u.a.number == 17, "number +10"); await hit("-1"); ok(u.a.number == 16, "number -1"); await hit(">"); ok(u.a.emblem == 1, "emblem")
	var le: LineEdit = u.col.find_children("*", "LineEdit", true, false)[0]; await click(le.get_global_rect().get_center()); ok(le.has_focus(), "callsign focus"); le.select_all()
	for ch in "WREN": var e := InputEventKey.new(); e.unicode = ch.unicode_at(0); e.keycode = ch.unicode_at(0) as Key; e.pressed = true; Input.parse_input_event(e); await w(1)
	await w(3); ok(u.a.callsign == "WREN", "typed callsign -> " + str(u.a.callsign))
	var code := u.code_l.text; var want := u.a.duplicate(); ok(Appearance.decode(code).get("callsign", "") == "WREN" and Appearance.clean(Appearance.decode(code)) == want, "code round trip " + code)
	await hit("RECON"); ok(u.a.helmet == Appearance.PRESETS.RECON.helmet and u.a.vest == Appearance.PRESETS.RECON.vest and u.a.callsign == "WREN", "preset keeps callsign"); await hit("SURPRISE ME"); ok(u.a.callsign == "WREN", "random keeps callsign")
	u.code_l.text = "nonsense"; await hit("USE CODE"); ok(u.code_l.text != "nonsense", "bad code refused"); u.code_l.text = code; await hit("USE CODE"); ok(u.a == want, "pasted code applied")
	for v in ["FULL BODY", "CHEST", "HEAD", "FRONT / BACK", "WEAPON"]: await hit(v)
	ok(not u.armed and u.op.weapon == null, "weapon toggle"); var y := u.yaw; var m0 := get_viewport().get_final_transform() * Vector2(800, 420); var e1 := InputEventMouseButton.new(); e1.button_index = MOUSE_BUTTON_LEFT; e1.pressed = true; e1.position = m0; Input.parse_input_event(e1); await w(2); var mm := InputEventMouseMotion.new(); mm.position = m0 + Vector2(80, 0); mm.relative = Vector2(80, 0); Input.parse_input_event(mm); await w(2); ok(absf(u.yaw - y) > .3, "drag turns the model")
	var e2 := InputEventMouseButton.new(); e2.button_index = MOUSE_BUTTON_LEFT; e2.position = m0; Input.parse_input_event(e2); await w(2)
	await hit("SAVE OPERATOR"); ok(G.appearance == want, "saved"); G.appearance = {}; G.load_save() if G.has_method("load_save") else G._ready(); ok(G.appearance == want, "still there after reload")
	# what a lobby would do: eight players all asking for the same colour
	var taken: Array = []
	for i in 8: taken.append(Appearance.distinct_accent(0, taken))
	var uniq := {}; for x in taken: uniq[x] = 1
	ok(uniq.size() == 8, "eight players get eight colours %s" % str(taken)); var seen := {}; for i in 2000: var r := Appearance.random(i); ok(Appearance.clean(Appearance.decode(Appearance.encode(r))) == r, "code %d" % i) if Appearance.clean(Appearance.decode(Appearance.encode(r))) != r else null; seen[Appearance.encode(r)] = 1
	print("distinct of 2000: ", seen.size()); print("DONE bad=", bad); get_tree().quit()
