extends Node3D
# dev-only: photo studio for operators. args: poses | line | faces
func w(n: int) -> void:
	for i in n: await get_tree().process_frame
var k := 0
func snap(c: Camera3D, p: Vector3, to: Vector3, fov: float) -> void:
	c.fov = fov; c.look_at_from_position(p, to); await w(2)
	for i in (2 if k == 0 else 1): RenderingServer.force_draw(false)
	k += 1; get_viewport().get_texture().get_image().save_png("/tmp/o%d.png" % k); print("shot ", k)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); var a := OS.get_cmdline_user_args(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.018, .021, .024); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .8); e.ambient_light_energy = .35; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.1; e.ssao_enabled = true; e.ssao_radius = .35; e.glow_enabled = true; e.glow_intensity = .3; var we := WorldEnvironment.new(); we.environment = e; add_child(we); get_viewport().msaa_3d = Viewport.MSAA_4X
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); fl.mesh = pm; fl.material_override = load("res://materials/concrete.tres"); add_child(fl)
	for l in [[Vector3(-3.2, 3.6, 4.6), Color(1, .93, .84), 14.0, true], [Vector3(4.6, 2.0, 2.6), Color(.55, .74, 1), 5.0, false], [Vector3(2.4, 3.4, -4.2), Color(.85, .92, 1), 22.0, true], [Vector3(-3.0, 3.0, -3.8), Color(1, .75, .55), 10.0, false]]: var q := SpotLight3D.new(); add_child(q); q.look_at_from_position(l[0], Vector3(0, .9, 0)); q.light_color = l[1]; q.light_energy = l[2]; q.spot_range = 16; q.spot_angle = 50; q.shadow_enabled = l[3]; q.light_size = .1
	var c := Camera3D.new(); add_child(c); c.current = true; var dflt := {"shotgun": {}, "carbine": {}, "pistol": {}}; for x in dflt: dflt[x] = G.loadout.att[x]
	var L := []; for n in Appearance.PRESETS: var i := L.size(); L.append(Appearance.clean(Appearance.PRESETS[n].merged({"number": [3, 11, 27, 42][i], "emblem": [4, 5, 1, 6][i], "skin": [1, 4, 2, 0][i], "callsign": n})))
	var set_ := "poses"; for x in a: if x in ["poses", "line", "faces", "arms", "ui", "final", "loco", "lobby", "beasts"]: set_ = x
	match set_:
		"final":
			for i in 4: var o := OperatorModel.create(L[i]); add_child(o); o.t = i * 7.0; o.position.x = (i - 1.5) * 1.12; if i < 3: o.arm(["shotgun", "carbine", "pistol"][i], dflt[["shotgun", "carbine", "pistol"][i]])
			await w(8); await snap(c, Vector3(0, 1.2, 6.0), Vector3(0, .93, 0), 25); await snap(c, Vector3(0, 1.5, -6.0), Vector3(0, .93, 0), 25)
			for i in 4: await snap(c, Vector3((i - 1.5) * 1.12 + .40, 1.70, 1.75), Vector3((i - 1.5) * 1.12, 1.52, 0), 23)
			var u := OperatorUI.new(); add_child(u); await w(30); await snap(c, Vector3(0, 1, 5), Vector3(0, 1, 0), 30)
		"line", "faces":
			for i in 4: var o := OperatorModel.create(L[i]); add_child(o); o.t = i * 7.0; o.position.x = (i - 1.5) * 1.12; if i < 3: o.arm(["shotgun", "carbine", "pistol"][i], dflt[["shotgun", "carbine", "pistol"][i]])
			await w(8)
			if set_ == "line": await snap(c, Vector3(0, 1.25, 6.2), Vector3(0, .93, 0), 26); await snap(c, Vector3(0, 1.5, -6.2), Vector3(0, .93, 0), 26)
			else:
				for i in 4: await snap(c, Vector3((i - 1.5) * 1.12 - .45, 1.70, 1.7), Vector3((i - 1.5) * 1.12, 1.50, 0), 25)
		"arms":
			for i in 3: var o := OperatorModel.create(L[i]); add_child(o); o.position.x = (i - 1) * 1.5; o.arm(["shotgun", "carbine", "pistol"][i], dflt[["shotgun", "carbine", "pistol"][i]])
			var d := OperatorModel.create(L[3], "dead"); d.blood = .45; d.dirt = .95; add_child(d); d.position = Vector3(0, 0, 1.6); d.rotation.y = .5
			await w(8); await snap(c, Vector3(.5, 1.7, 5.4), Vector3(0, .85, .4), 32)
			for i in 3: await snap(c, Vector3((i - 1) * 1.5 + .95, 1.45, 1.35), Vector3((i - 1) * 1.5, 1.18, .2), 34)
		"ui":
			var u := OperatorUI.new(); add_child(u); await w(30); await snap(c, Vector3(0, 1, 5), Vector3(0, 1, 0), 30); u.tab = "paint"; u._use(Appearance.PRESETS.RECON); await w(3); await snap(c, Vector3(0, 1, 5), Vector3(0, 1, 0), 30); u.view = "head"; u.tab = "id"; u._fill(); await w(40); await snap(c, Vector3(0, 1, 5), Vector3(0, 1, 0), 30)
		"loco":
			var S := [["", Vector2(0, 1.6), 0.0, 0.0, 0.0, .18], ["", Vector2(0, 4.6), 0.0, 0.0, 0.0, .30], ["", Vector2(.3, .9), 1.0, 0.10, 1.0, .1], ["", Vector2.ZERO, 0.0, .15, 1.0, 0.0], ["carry", Vector2(0, 1.4), 0.0, 0.0, 0.0, .6], ["rope", Vector2.ZERO, 0.0, .2, 0.0, 0.0], ["down", Vector2.ZERO, 0.0, 0.0, 0.0, 0.0]]
			for i in 7:
				var o := OperatorModel.create(L[i % 4]); o.loco = true; add_child(o); o.position.x = (i - 3) * 1.25; o.rotation.y = .75; if i < 4: o.arm(["carbine", "shotgun", "carbine", "pistol"][i], dflt[["carbine", "shotgun", "carbine", "pistol"][i]])
				o.set_process(false); o.rig = S[i][0]; o.move = S[i][1]; o.crouch = S[i][2]; o.pitch = S[i][3]; o.aim = S[i][4]; o.phase = S[i][5]; o._pose(0.0)
				if i == 4: var r: Node3D = LevelLoader.fetch("recorder").instantiate(); add_child(r); r.position = o.position + o.basis.z * .42 + Vector3.UP * .94; r.rotation.y = o.rotation.y
			await w(8); await snap(c, Vector3(0, 1.5, 9.4), Vector3(0, .95, 0), 27); await snap(c, Vector3(-3.4, 1.4, 4.2), Vector3(-2.2, .95, 0), 34)
		"beasts":
			var lv := Node3D.new(); add_child(lv); G.level = lv; var xs := [-3.6, -2.7, -1.75, .1, 3.0]; var ks := [1, 1, 1, 0, 2]
			for i in 5: var b := Creature.spawn(Vector3(xs[i], .02, [.7, -.2, .9, .2, -.3][i]), Creature.WANDER, PI + [.5, .2, -.3, .35, .45][i], ks[i]); b.set_physics_process(false); b.rig.alert = 1.0; b.rig.jaw = [.5, .9, .3, .5, .9][i]; b.rig.phase = i * .23; b.rig.speed = [3.0, 0.0, 2.0, 1.2, .6][i]
			await w(12); await snap(c, Vector3(0, 1.5, 7.6), Vector3(0, .75, 0), 34); await snap(c, Vector3(.5, 2.6, 2.2), Vector3(3.0, 1.35, -.3), 36)
		"lobby":
			Net.host_game(); var nm := ["ROOK", "MOLE", "WREN", "TALLOW"]
			for i in 3: var a_ := Appearance.random(i + 3); a_.callsign = nm[i + 1]; Net.roster[100 + i] = {"name": nm[i + 1], "app": Appearance.encode(a_), "load": {"primary": ["shield", "shotgun", "carbine"][i], "att": {}}, "ready": i != 1}
			Net._push(); G.main = Node.new(); G.main.set_script(load("res://scripts/main.gd")); G.main.where = "title"; var mn := Menus.new(); add_child(mn); mn.coop(); await w(10); await snap(c, Vector3(0, 1, 5), Vector3(0, 1, 0), 30)
		"poses":
			var ps := ["armed", "folded", "console", "dead"]
			for i in 4:
				var o := OperatorModel.create(L[i], "idle" if i == 0 else ps[i]); o.blood = .45 if i == 3 else 0.0; o.dirt = .95 if i == 3 else .4
				add_child(o); o.position = Vector3((i - 1.5) * 1.3, 0, 0); if i == 0: o.arm("shotgun", dflt.shotgun)
			await w(8); await snap(c, Vector3(-.2, 1.5, 5.6), Vector3(0, .80, .1), 30)
			for i in 3: await snap(c, Vector3((i - 1.5) * 1.3 + [.75, -.6, .9][i], 1.45, 1.45), Vector3((i - 1.5) * 1.3, 1.12, .2), 34)
			await snap(c, Vector3(1.95 - 1.5, 1.35, 1.5), Vector3(1.95, .3, .25), 40)
	get_tree().quit()
