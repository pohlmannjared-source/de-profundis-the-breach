extends "res://tools/econtest.gd"
# dev-only: the map inspector with real keys
func key(k: Key, t := .1) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e); await w(t)
func lmb() -> void:
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = Vector2(640, 360); Input.parse_input_event(e); await w(.05)
func title() -> void:
	Inspector.notes = []; var p0: String = str(G.progress); await click("MAP INSPECTOR"); await w(3.0); var I = G.main.inspector
	for lv in ["mission1", "hub", "tutorial", "mission2", "mission3"]:
		if lv != "mission1": await key(KEY_TAB); await click({"hub": "Operations", "tutorial": "Training", "mission2": "Black Water", "mission3": "Load-Bearing"}[lv]); await w(3.5)
		ok(G.main.where == lv and get_tree().paused and I.cam.current, "%s open and held still, places %d" % [lv, G.level.L.marks.size()]); var o: Vector3 = I.cam.global_position; await key(KEY_W, .5); ok(I.cam.global_position.distance_to(o) > 2.0, "flies: %.1f m, now at %s" % [I.cam.global_position.distance_to(o), I.cam.global_position.snapped(Vector3.ONE * .1)]); I.cam.rotation.x = -.6
		await lmb(); await w(.3); ok(I.panel != null, "asks for a note"); await click("Floating"); var te: TextEdit = I.panel.find_children("*", "TextEdit", true, false)[0]; te.text = "test on " + lv; await key(KEY_ENTER); ok(I.panel == null and Inspector.notes.size() > 0 and Inspector.notes[-1].text == "test on " + lv and Inspector.notes[-1].type == "Floating", "saved")
		await many(); Inspector.notes = Inspector.notes.filter(func(q): return str(q.text).begins_with("test")); Inspector.write_notes()
	print("#\n" + Inspector.report()); I._export(); print("#  ", I.tip.text); Inspector.notes = []; Inspector.read_notes(); ok(Inspector.notes.size() == 5, "read back 5"); await key(KEY_TAB); await click("test on hub"); await w(3.5); ok(G.main.where == "hub", "flew to a note on another map"); await key(KEY_ESCAPE); await click("MAIN MENU"); await w(1.5); ok(G.main.where == "title" and not get_tree().paused and str(G.progress) == p0 and G.main.inspector == null, "back at the title, save untouched"); DirAccess.remove_absolute(Inspector.DIR + "notes.json")
func hub() -> void:
	await key(KEY_F8); await w(.3); var I = G.main.inspector; ok(I != null and get_tree().paused, "F8 steps out"); var p := P().global_position; await key(KEY_W, .5); ok(I.cam.global_position.distance_to(p) > 2.5 and P().global_position == p, "the body stays"); await key(KEY_TAB); await click("BACK TO THE GAME"); await w(.3); ok(G.main.inspector == null and not get_tree().paused and P().cam.current and P().hud.visible, "back in the body"); ev("fwd", true); await w(.8); ev("fwd", false); ok(P().global_position.distance_to(p) > .8, "and walking")
func many() -> void: # lots of notes, everywhere, through the real click and ENTER
	var I = G.main.inspector; var n0 := Inspector.notes.size(); var hit := {}; var names: Array = G.level.L.marks.keys(); var un := 0
	for i in 12:
		I.fly_to(G.level.m(names[i * 7 % names.size()]) + Vector3(0, 1.5, 0), i * 1.7, [-.9, -.3, 0.0, .5][i % 4]); await get_tree().process_frame
		var o: Vector3 = I.cam.global_position; var h: Dictionary = I.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - I.cam.global_basis.z * 80.0, 1 | 32)); if h and String(h.collider.name).begins_with("@"): un += 1; print("# click %d on unnamed %s" % [i, h.collider.name])
		await lmb(); await w(.05); if I.panel == null: ok(false, "no dialog at %d" % i); return
		I.panel.find_children("*", "TextEdit", true, false)[0].text = "n%d" % i; await key(KEY_ENTER, .03); hit[Inspector.notes[-1].on] = 1
	ok(Inspector.notes.size() == n0 + 12, "%s: 60 notes in a row, %d of them on unnamed things, %d different objects" % [G.main.where, un, hit.size()])

func rmb() -> void:
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_RIGHT; e.pressed = d; e.position = Vector2(640, 360); Input.parse_input_event(e); await w(.05)
func pic(q: Dictionary) -> String: return Inspector.DIR + "note_%03d.jpg" % int(q.n)
func tutorial() -> void: # deleting quickly, and changing your mind
	Inspector.notes = []; Inspector.binned = []; await key(KEY_F8); await w(.3); var I = G.main.inspector; var here: Vector3 = I.cam.global_position
	for i in 24: I.fly_to(here, i * .26, -.1); await get_tree().process_frame; await lmb(); await w(.05); I.panel.find_children("*", "TextEdit", true, false)[0].text = "x and z %d" % i; await key(KEY_ENTER, .03); var f := FileAccess.open(pic(Inspector.notes[-1]), FileAccess.WRITE); f.store_string("picture %d" % i); f.close()
	var n: int = Inspector.notes.size(); var q: Dictionary = Inspector.notes[4]; I.fly_to(here, 4 * .26, -.1); await w(.1); ok(n == 24 and I.over == q, "24 notes, aiming at one: " + I.aim.text)
	await rmb(); ok(Inspector.notes.size() == n - 1 and not Inspector.notes.has(q) and not FileAccess.file_exists(pic(q)), "right click: " + I.tip.text); await key(KEY_Z); ok(Inspector.notes[4] == q and FileAccess.get_file_as_string(pic(q)) == "picture 4", "Z: %s, picture too" % I.tip.text)
	I.fly_to(here, 9 * .26, -.1); await w(.1); await key(KEY_X); ok(Inspector.notes.size() == n - 1, "X: " + I.tip.text); I.fly_to(here, 0, 1.5); await w(.1); await key(KEY_X); ok(Inspector.notes.size() == n - 1, "looking at nothing: " + I.tip.text)
	I.fly_to(here, 23 * .26, -.1); await w(.1); await key(KEY_X); I.fly_to(here, 23 * .26 + .1, .3); await lmb(); await w(.1); await key(KEY_ENTER); await key(KEY_Z); var ns := Inspector.notes.map(func(x): return int(x.n)); ok(ns.size() == 24 - 0 and ns.all(func(x): return ns.count(x) == 1), "a number used again in between does not clash: %s" % str(ns.slice(-3)))
	await key(KEY_TAB); await w(.2); var sc: ScrollContainer = I.panel.find_children("*", "ScrollContainer", true, false)[0]; sc.scroll_vertical = 300; await w(.1); n = Inspector.notes.size(); var xs: Array = I.panel.find_children("*", "Button", true, false).filter(func(b): return b.text == "X"); ok(xs.size() == n, "an X on every row")
	xs[12].pressed.emit(); await w(.3); sc = I.panel.find_children("*", "ScrollContainer", true, false)[0]; ok(Inspector.notes.size() == n - 1 and sc.scroll_vertical == 300, "one press, list stays at %d" % sc.scroll_vertical); print("#  panel ", I.panel.get_child(1).size, " of ", I.root.size)
	for i in 3: Inspector.notes[i].done = true
	I._menu(); await w(.2); await click("DELETE DONE"); ok(Inspector.notes.size() == n - 1, "asks first"); await click("PRESS AGAIN"); ok(Inspector.notes.size() == n - 4, "done ones gone: " + I.tip.text); await click("UNDO"); await w(.2)
	print("#  after undo %d of %d" % [Inspector.notes.size(), n - 1]); await click("DELETE ALL"); await click("PRESS AGAIN"); await w(.2); ok(Inspector.notes.is_empty() and DirAccess.get_files_at(Inspector.DIR).size() == 1, "all gone, pictures too"); await key(KEY_ESCAPE); await key(KEY_Z); ok(Inspector.notes.size() == n - 1, "and all back: " + I.tip.text)
	Inspector.notes = []; Inspector.read_notes(); ok(Inspector.notes.size() == n - 1, "saved like that")
