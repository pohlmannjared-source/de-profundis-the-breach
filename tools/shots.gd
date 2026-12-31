extends Node
# dev-only: stages moments in a level and saves pictures of exactly what the player sees
var k := 0
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func P() -> Player: return G.player
func snap() -> void: # two draws so exposure and HUD settle
	k += 1; get_tree().paused = get_tree().paused; for i in (2 if k == 1 else 1): RenderingServer.force_draw(false); await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/g%d.jpg" % k, .92); print("shot ", k)
func at(p: Vector3, to: Vector3) -> void:
	P().global_position = p; P().velocity = Vector3.ZERO; await w(.25); P().global_position = p; var d := to - (p + Vector3.UP * P().height); P().rotation.y = atan2(-d.x, -d.z); P().head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length()); P().sway = Vector2.ZERO; await w(.12)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; RenderingServer.render_loop_enabled = false; await w(1.2); var L = G.level; if "env" in L and L.env: L.env.volumetric_fog_enabled = "fog" in OS.get_cmdline_user_args()
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED; get_viewport().scaling_3d_scale = .55; get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().positional_shadow_atlas_size = 2048; if P(): P().hud.fade = 0; P().hud.fade_to = 0; P().god = true
	var a := ""; for x in OS.get_cmdline_user_args(): if x.begins_with("set="): a = x.substr(4)
	await call(a, L); get_tree().quit()
func one(L) -> void: kill_all(); L.L.set_group("power", true); P().torch_on = true; P()._torch_refresh(); var c := Creature.spawn(Vector3(3.2, .0, 26.6), Creature.HUNT, 0); c.set_physics_process(false); c.rig.speed = 3.0; c.rig.alert = 1; c.rig.jaw = .9; await at(Vector3(1.6, 0, 22.8), Vector3(3.0, .75, 26.6)); c.rotation.y = .3; await w(.5); await snap()
func title(_L) -> void: await w(.5); await snap()
func hub(L) -> void:
	await at(L.m("start"), Vector3(0, 1.0, -3)); await snap(); await at(Vector3(-12.4, 0, -.6), Vector3(-12.4, 1.2, -3.5)); await snap(); await at(Vector3(0, 0, -7.6), Vector3(0, 1.8, -14.6)); await snap()
func ui(L) -> void:
	G.main.show_loadout(Callable()); await w(.6); await snap(); G.main.find_children("*", "LoadoutUI", true, false)[0].queue_free(); G.main.show_brief(Callable()); await w(.3); await snap()
func range_(L) -> void:
	await w(1); for i in L.ints_() if L.has_method("ints_") else L.find_children("*", "Interact", true, false): if i.prompt.contains("carbine"): i.fire()
	await w(1.0); await at(Vector3(1.0, 0, 47.2), Vector3(0, 1.0, 57)); P().hud.fade = 0; await snap(); Input.action_press("aim"); await w(.6); await snap(); Input.action_release("aim")
	var l: Dictionary = G.DEFAULT.duplicate(true); l.primary = "shield"; P().equip(l); P().disarm(false); await w(.6); await snap(); Input.action_press("aim"); await w(.6); await snap(); Input.action_release("aim"); l.primary = "shotgun"; P().equip(l); P().disarm(false); await w(.6); await snap()
func kill_all() -> void: for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
func mis(L) -> void:
	L.L.set_group("power", false); kill_all(); await w(.2); P().torch_on = true; P()._torch_refresh(); await at(Vector3(0, 0, 12), Vector3(0, 1.2, 0)); await snap(); await at(Vector3(.3, 0, 9), Vector3(.2, 1.1, 25)); await snap()
	var c := Creature.spawn(Vector3(.4, .05, 13.6), Creature.HUNT, 0); c.set_physics_process(false); c.rig.speed = 3.0; c.rig.alert = 1; c.rig.jaw = .9; await at(Vector3(.1, 0, 9.6), Vector3(.4, .8, 13.6)); c.rotation.y = 0.08; await w(.5); await snap(); c.queue_free()
	L.L.set_group("power", true); await at(Vector3(-27, 0, 30.4), Vector3(-30.6, .8, 30.4)); await snap(); await at(Vector3(15.4, 0, 33.2), Vector3(20, 1.2, 34)); await snap()
func deep(L) -> void:
	kill_all(); await w(.2); P().torch_on = true; P()._torch_refresh(); await at(Vector3(24, 0, 34), Vector3(31, .9, 35.5)); await snap(); await at(Vector3(36.4, -16, 34.2), Vector3(42, -15, 38)); await snap(); await at(Vector3(43.2, -16, 33.4), Vector3(47, -15.4, 31.2)); await snap()
	var c := Creature.spawn(Vector3(45.2, -15.9, 31.6), Creature.LISTEN, 0); c.set_physics_process(false); c.rotation.y = 1.2; await at(Vector3(43.4, -16, 32.4), Vector3(45.2, -15.1, 31.6)); P().nvg_on = true; P().torch_on = false; P()._torch_refresh(); await w(.4); await snap()
func glass(L) -> void: L._specimen(); await w(.5); await at(L.m("obs") + Vector3(.5, 0, .3), Vector3(-2.5, -9.0, 116)); var c = get_tree().get_nodes_in_group("creature")[0]; c.set_physics_process(false); c.global_position = Vector3(-2.4, -9.95, 115.2); c.rotation.y = 0; await w(.3); await snap()

func brk(L) -> void:
	L._dark(); await w(.2); P().global_position = L.m("dark") + Vector3(0, .1, .6); await w(2.6); P().torch_on = true; await w(.2); P().nvg_on = true; P()._torch_refresh(); await w(.3); L.used["battery"] = 1; P().torch_on = false; P()._torch_refresh(); await w(.3); P().hud.clear_say()
	var b: Node3D = L.tag("panel3"); await at(Vector3(b.global_position.x - 1.25, 0, b.global_position.z + .25), b.global_position + Vector3(-.2, 0, 0)); await w(.2); var br: Interact = P().focus; print("focus ", br); br.hold = 100000.0; P().hold_t = 62000.0
	var e := InputEventAction.new(); e.action = "use"; e.pressed = true; Input.parse_input_event(e); await w(.5); P().hold_t = 62000.0; await snap()
func ops(_L) -> void: ## four operators side by side in a plain studio, from the real game models
	var S := Node3D.new(); G.level.add_child(S); S.position = Vector3(0, 60, 0); var e: Environment = G.level.env; e.ambient_light_energy = .20; e.glow_intensity = .35; P().hud.visible = false; P().set_process(false); P().set_physics_process(false); P().vm.visible = false
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; fl.material_override = load("res://materials/concrete.tres"); S.add_child(fl)
	var looks := []; for k in Appearance.PRESETS: looks.append(Appearance.clean(Appearance.PRESETS[k].merged({"number": [3, 11, 27, 42][looks.size()], "emblem": [4, 5, 1, 6][looks.size()], "skin": [1, 4, 2, 0][looks.size()], "callsign": k})))
	for i in 4: var o := OperatorModel.create(looks[i]); S.add_child(o); o.position.x = (i - 1.5) * 1.12; if i < 3: o.arm(["shotgun", "carbine", "pistol"][i], G.loadout.att[["shotgun", "carbine", "pistol"][i]]); o.show_tag(false)
	for l in [[Vector3(-3.2, 3.4, 4.2), Color(1, .93, .84), 60.0, true], [Vector3(4.2, 2.2, 2.4), Color(.55, .74, 1), 26.0, false], [Vector3(.4, 3.2, -4.0), Color(.85, .92, 1), 50.0, true]]: var q := SpotLight3D.new(); S.add_child(q); q.look_at_from_position(S.position + l[0], S.position + Vector3(0, 1, 0)); q.light_color = l[1]; q.light_energy = l[2]; q.spot_range = 14; q.spot_angle = 48; q.shadow_enabled = l[3]; q.light_size = .12
	var c := P().cam; c.top_level = true; get_viewport().scaling_3d_scale = 1.0; c.fov = 27; c.look_at_from_position(S.position + Vector3(0, 1.15, 5.9), S.position + Vector3(0, .96, 0)); await w(.6); await snap()
	c.look_at_from_position(S.position + Vector3(-.4, 1.5, -5.9), S.position + Vector3(0, .98, 0)); await w(.3); await snap()
	c.fov = 24
	for i in 4: c.look_at_from_position(S.position + Vector3((i - 1.5) * 1.12 - .42, 1.72, 1.85), S.position + Vector3((i - 1.5) * 1.12, 1.52, 0)); await w(.2); await snap()

func fixes(L) -> void:
	if G.main.where == "hub": await at(Vector3(-12.1, 0, -1.7), Vector3(-12.1, 1.55, -3.8)); await snap(); return
	if G.main.where == "mission1": L.hoist.goal = 0.0; L.hoist.n.position.y = 0.0; P().torch_on = true; P()._torch_refresh(); await at(Vector3(0, 0, 5.6), Vector3(0, .2, 2.0)); await snap(); return
	await w(1.0); P().disarm(true); await at(Vector3(-3.6, 0, 46.2), Vector3(-3.6, .95, 44.9)); await snap(); P().disarm(false); await at(Vector3(4.2, 0, 50.0), Vector3(5.6, .95, 52.0)); L.beacon(true); await w(.2); await snap()
	await at(Vector3(5.6, 0, 46.2), Vector3(5.6, 1.1, 52.0)); await snap()

func stand(L) -> void:
	await w(.6); P().vm.visible = false; await at(Vector3(4.35, 0, 50.6), Vector3(5.6, 1.0, 51.9)); L.beacon(true); await w(.2); await snap()

func bigger(L) -> void:
	L.set_process(false); L.over = true; L.hoist.set_physics_process(false); L.hoist.goal = 0.0; L.hoist.n.position.y = 0.0; L.L.set_group("power", true); kill_all(); P().torch_on = true; P()._torch_refresh(); P().vm.visible = false; P().hud.visible = false; P().riding = false; await w(.4)
	for q in [["q1", Vector3(3.2, 0, 50.0), Vector3(-1, 1.2, 56)], ["q2", Vector3(5.9, 0, 48.4), Vector3(10.5, .9, 46.0)], ["pump", Vector3(-10.0, 0, 51.4), Vector3(-17.5, .9, 58.5)], ["sort", Vector3(28.6, 0, 50.8), Vector3(24.0, 1.0, 60.0)], ["winch", Vector3(34.2, 0, 59.2), Vector3(38.8, 1.2, 60.6)]]: await at(q[1], q[2]); await snap()
	var c := Creature.spawn(Vector3(50.0, -17, 72.0), Creature.DORMANT, .8, Creature.MATRIARCH); c.set_physics_process(false); c.rig.crouch = .8; c.rig.jaw = .2
	for i in 4: var r := Creature.spawn(Vector3(46.6 + i * 1.1, -17, 71.0 + sin(i * 2.0) * .9), Creature.WANDER, i * 1.3, Creature.RUNT); r.set_physics_process(false); r.rig.phase = i * .3; r.rig.speed = 1.0
	await at(Vector3(43.0, -17.0, 66.8), Vector3(49.0, -16.2, 72.0)); await snap()

func nest(L) -> void:
	L.set_process(false); L.over = true; L.hoist.set_physics_process(false); L.L.set_group("power", true); kill_all(); P().torch_on = true; P()._torch_refresh(); P().vm.visible = false; P().hud.visible = false; P().riding = false; await w(.4); await at(Vector3(35.4, 0, 59.6), Vector3(38.8, 1.3, 60.4)); await snap()
	var c := Creature.spawn(Vector3(47.2, -17, 70.2), Creature.DORMANT, .9, Creature.MATRIARCH); c.set_physics_process(false); c.rig.crouch = .6; c.rig.jaw = .25
	for i in 4: var r := Creature.spawn(Vector3([44.4, 45.4, 48.8, 49.6][i], -17, [69.0, 72.0, 68.4, 71.6][i]), Creature.WANDER, i * 1.7, Creature.RUNT); r.set_physics_process(false); r.rig.phase = i * .3; r.rig.speed = 1.0
	await at(Vector3(43.4, -17.0, 66.0), Vector3(47.0, -16.0, 70.4)); await snap()

func beast(p: Vector3, yaw: float, st := Creature.HUNT, k := 0) -> Creature:
	var c := Creature.spawn(p, st, yaw, k); c.set_physics_process(false); c.rig.speed = 2.0; c.rig.alert = 1; c.rig.jaw = .8
	for i in 90: c._float(1.0 / 30)
	return c
func lit(on := true) -> void: P().torch_on = on; P()._torch_refresh()
func m2(L) -> void:
	kill_all(); L.hoist.n.position.y = 34.0; P().hud.clear_say(); lit(); await w(.2)
	var c := beast(Vector3(-17.4, -1.5, 34.8), -1.4); await at(Vector3(-12.6, -1.5, 32.9), Vector3(-18, -.6, 35.0)); await snap(); c.queue_free()
	await at(Vector3(-39.6, -1.5, 33.6), Vector3(-45.6, .6, 35.8)); await snap()
	L._sluice(0, true); for q in get_tree().get_nodes_in_group("water"): if q.get_meta("id") == "east": q.global_position.y = -1.8
	await at(Vector3(23.4, -2.4, 34.0), Vector3(34, -.4, 45)); await snap()
	await at(Vector3(-24.6, 0, 65.6), Vector3(-29.0, .8, 72.0)); await snap()
func m2b(L) -> void:
	kill_all(); L.hoist.n.position.y = 34.0; P().hud.clear_say(); lit(); await w(.2); await at(Vector3(25.0, -2.4, 54.6), Vector3(25, -2.4, 60)); await snap()
	for q in get_tree().get_nodes_in_group("water"): if q.get_meta("id") == "cistern": q.global_position.y = -.35
	var c := beast(Vector3(-7.4, -3.4, 78.4), .9, Creature.HUNT, 2); await at(Vector3(-2.6, 0, 82.4), Vector3(-7.0, .3, 78.0)); await snap(); c.queue_free()
	L.survivor.set_physics_process(false); L.survivor.global_position = Vector3(18.0, 0, 109.0); L.survivor.found = true; L.survivor.op.crouch = 0.0; await at(Vector3(16.2, 0, 107.2), Vector3(18.0, 1.1, 109.2)); L.survivor.look_at(Vector3(16.2, 0, 107.2)); await w(.4); await snap()
func m3(L) -> void:
	kill_all(); L.hoist.n.position.y = 34.0; P().hud.clear_say(); lit(); await w(.2); await at(Vector3(-8.4, 0, 15.2), Vector3(-13.6, .5, 12.0)); await snap()
	await at(Vector3(4.2, 0, 39.0), Vector3(-.6, 1.9, 44.8)); await snap()
	L._set_jack(0, "jack1", true); for i in 3: L._stroke(0, true)
	await at(Vector3(1.6, 0, 42.0), Vector3(.3, 1.7, 44.6)); await snap()
	await at(Vector3(5.0, -12, 127.0), Vector3(-6, -9.2, 137.0)); await snap(); await at(Vector3(4.6, -12, 145.0), Vector3(11, -12.6, 153)); await snap()
func hubteo(L) -> void:
	G.progress.accepted = true; G.progress.mission1 = true; G.progress.mission2 = true; G.progress.sel = 2; L._teo(); L.hud.clear_say(); await w(.6); var t: OperatorModel = null
	for o in L.get_children(): if o is OperatorModel and o.look.callsign == "TEO": t = o
	print("shot teo at ", t.global_position, " med ", L.m("med")); await at(t.global_position + (Vector3(0, .1, 0) - t.global_position).normalized() * 2.2, t.global_position + Vector3.UP * 1.1); await snap()
	G.main.show_brief(Callable()); await w(.4); await snap(); G.main.menus.missions(); await w(.4); await snap()
func hostview(_L) -> void:
	Net.host_game(); G.progress.accepted = false; await G.main.go("hub"); await w(1.2); P().hud.fade = 0; P().hud.fade_to = 0; await at(Vector3(-5, .18, 4.4), Vector3(0, 1.0, -2.0)); await snap()
	var a := Appearance.random(9); a.callsign = "BRAVO"; a.accent = 4; Net.roster[7] = {"name": "BRAVO", "app": Appearance.encode(a), "load": {"primary": "carbine", "att": G.DEFAULT.att}, "ready": false}; Net.sync_mates(); var q: Squadmate = Net.mates[7]; q.feed(PackedFloat32Array([-3.4, 0, 2.6, .8, 0, 1.72, 0, 0, 8192, 1, 100, 0, 9, 1])); await w(.6); await at(Vector3(-5, .18, 4.4), Vector3(-2.4, 1.0, 1.6)); await snap()
	P().ui = true; G.main.menus.pause(); await w(.3); await snap()

func salvage(_L) -> void: ## the finds, side by side in a plain studio
	var S := Node3D.new(); G.level.add_child(S); S.position = Vector3(0, 60, 0); var e: Environment = G.level.env; e.ambient_light_energy = .25; P().hud.visible = false; P().set_process(false); P().set_physics_process(false); P().vm.visible = false
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; fl.material_override = load("res://materials/concrete.tres"); S.add_child(fl)
	var n := ["s_tape", "s_core", "s_board", "s_jar", "s_fossil", "s_drum", "s_motor", "s_bag"]
	for i in 8: var o: Node3D = LevelLoader.fetch(n[i]).instantiate(); S.add_child(o); o.position = Vector3((i % 4 - 1.5) * .46, 0, (int(i / 4) - .5) * .52); o.rotation.y = -.35
	for i in 2: var o: Node3D = LevelLoader.fetch(["tradedesk", "upstation"][i]).instantiate(); S.add_child(o); o.position = Vector3(-6 + i * 2.6, 0, 0); o.rotation.y = .3 - i * .5
	for l in [[Vector3(-2.2, 2.6, 2.2), Color(1, .93, .84), 26.0, true, Vector3.ZERO], [Vector3(2.6, 1.6, 1.4), Color(.55, .74, 1), 12.0, false, Vector3.ZERO], [Vector3(-7.4, 3.6, 4.2), Color(1, .93, .84), 60.0, true, Vector3(-4.7, .8, 0)], [Vector3(-2.2, 2.4, 3.2), Color(.55, .74, 1), 20.0, false, Vector3(-4.7, .8, 0)]]: var q := SpotLight3D.new(); S.add_child(q); q.look_at_from_position(S.position + l[0], S.position + l[4]); q.light_color = l[1]; q.light_energy = l[2]; q.spot_angle = 40; q.spot_range = 14; q.shadow_enabled = l[3]
	var c := P().cam; c.top_level = true; get_viewport().scaling_3d_scale = 1.0; c.fov = 30; c.look_at_from_position(S.position + Vector3(0, 1.75, 2.35), S.position + Vector3(0, .05, .02)); await w(.6); await snap()
	c.fov = 36; c.look_at_from_position(S.position + Vector3(-4.7, 1.9, 5.2), S.position + Vector3(-4.7, 1.05, 0)); await w(.3); await snap()

func econ(L) -> void: ## hub: map, desk, station, armoury with prices, range, scope
	G.progress.cash = 1340; G.progress.mission1 = true; G.progress.owned = ["smg"]; G.progress.stash = [["fossil", 805], ["jar", 285], ["motor", 520], ["tape", 120]]; G.progress.up = {"health": 1, "regen": 0, "carry": 2, "revive": 0, "loot": 0}; L._objective()
	await at(L.m("desk") + Vector3(.9, 0, -2.3), L.m("desk") + Vector3(0, 1.0, .2)); await snap(); await at(L.m("fit") + Vector3(-1.1, 0, 2.6), L.m("fit") + Vector3(-.3, 1.2, 0)); await snap()
	G.main.show_desk(TradeUI.new(), Callable()); await w(.6); await snap(); G.main.find_children("*", "TradeUI", true, false)[0].queue_free(); G.main.show_desk(UpgradeUI.new(), Callable()); await w(.4); await snap(); G.main.find_children("*", "UpgradeUI", true, false)[0].queue_free()
	G.main.show_loadout(Callable()); await w(.3); var u = G.main.find_children("*", "LoadoutUI", true, false)[0]; u.want = "marksman"; u._all(); await w(.3); await snap(); u.queue_free(); G.main.show_brief(Callable()); await w(.3); await snap(); G.main.unpause()
	await at(Vector3(-18.9, 0, 2.1), Vector3(-34, 1.0, 1.9)); await w(.6); P().hud.card(""); await snap()
	for q in [["carbine", {"optic": "scope", "muzzle": "none", "under": "none", "light": "light"}], ["marksman", {}]]:
		var l: Dictionary = G.DEFAULT.duplicate(true); l.primary = q[0]; if q[1].size(): l.att[q[0]] = q[1]
		P().equip(l); P().disarm(false); await w(.4); await at(Vector3(-20.0, 0, 2.1), Vector3(-31.0, .85, 2.1)); Input.action_press("aim"); await w(1.0); await snap(); Input.action_release("aim"); await w(.4)
	for q in ["lmg", "smg", "axe"]: L._try(q); await w(.7); await snap()
func loot(L) -> void: ## in a level: finds on the ground, full pack on the HUD, a lost pack
	kill_all(); L.L.set_group("power", true); P().torch_on = true; P()._torch_refresh(); P().pack = [["motor", 400], ["core", 140]]; P().heft(); var o: Vector3 = L.m("station") + Vector3(0, .02, 4.0); var i := 0
	for k in ["tape", "core", "board", "jar", "fossil", "drum", "motor"]: L._sal_drop(k, Salvage.KINDS[k][4], o + Vector3((i % 4 - 1.5) * .62, .1, int(i / 4) * .7)); i += 1
	L._sal_bag([["fossil", 620], ["jar", 220]], o + Vector3(1.7, .1, 1.2), 1, "MOLE"); L.hud.markers = []; await at(o + Vector3(-.4, 0, -1.5), o + Vector3(-.1, .1, .2)); await w(.3); await snap()
	P().god = false; G.progress.up.revive = 1; Salvage.risen = false; P().hurt(500, P().global_position, true); await w(1.2); P().rise = 1.2; await snap()

func insp(L) -> void: ## the map inspector
	await w(.5); get_viewport().scaling_3d_scale = .8; P().hud.visible = false; Inspector.notes = [{"n": 1, "level": "mission1", "type": "Hole or gap", "text": "Gap in the floor by the wall", "pos": [28.6, 0.0, 34.0], "cam": [25, 1.7, 34], "yaw": 0, "pitch": 0, "on": "", "near": "camp", "done": false}, {"n": 2, "level": "mission1", "type": "Too empty", "text": "Needs more Kilo equipment here", "pos": [31.0, .3, 37.0], "cam": [25, 1.7, 34], "yaw": 0, "pitch": 0, "on": "", "near": "camp", "done": false}]
	var I := Inspector.new(); G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false; I.cam.global_position = Vector3(23.6, 2.2, 32.6); I.cam.look_at(Vector3(30, .4, 36.0)); await w(.3); await snap()
	I.cam.global_position = Vector3(-6, 46, 10); I.cam.look_at(Vector3(8, 0, 44)); await w(.3); await snap()
func notes2(_L) -> void:
	RenderingServer.render_loop_enabled = true; get_viewport().scaling_3d_scale = .25; Inspector.notes = []; var I := Inspector.new(); G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false
	for i in 4:
		I.fly_to(G.level.m(["bench", "med", "lift", "hoist"][i]) + Vector3(0, 1.5, 0), i * 1.3, -.5); await get_tree().process_frame; await I._mark(); I.panel.find_children("*", "TextEdit", true, false)[0].text = "p%d" % i
		var b: Button = I.panel.find_children("*", "Button", true, false).filter(func(q): return q.text == "SAVE NOTE")[0]; b.pressed.emit(); await w(.2); print("shot note ", i, " picture ", FileAccess.file_exists(Inspector.DIR + "note_%03d.jpg" % (i + 1)))

func recheck(L) -> void: ## the user's own notes: same place, same view
	var N: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/notes/notes.json")); var only := OS.get_environment("NOTES").split(",", false); await w(.3); get_viewport().scaling_3d_scale = .75
	var I := Inspector.new(); Inspector.notes = []; Inspector.notes.append({"n": 0, "level": "x", "pos": [0, 0, 0]}); G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false; I.ui.visible = false; L.L.set_group("power", true)
	for q in N:
		if q.level != G.main.where or only.size() and not str(int(q.n)) in only: continue
		I.fly_to(Inspector.v3(q.cam), q.yaw, q.pitch); await w(.15); await snap(); DirAccess.rename_absolute("/tmp/g%d.jpg" % k, "/tmp/r%d.jpg" % int(q.n))

func cams(L) -> void: ## CAMS="x,y,z>x,y,z;..." : any views, inspector light
	await w(.3); get_viewport().scaling_3d_scale = .75; var I := Inspector.new(); Inspector.notes = [{"n": 0, "level": "x", "pos": [0, 0, 0]}]; G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false; I.ui.visible = false; L.L.set_group("power", true)
	if OS.get_environment("OPEN") != "": get_tree().paused = false; for k in L.doors: L._locker(k)
	if OS.get_environment("GATES") != "":
		for i in 3: L._sluice(i, true)
	await w(1.0); get_tree().paused = true
	for q in OS.get_environment("CAMS").split(";", false):
		var a := Array(q.split(">")[0].split(",")).map(func(z): return float(z)); var b := Array(q.split(">")[1].split(",")).map(func(z): return float(z)); I.cam.look_at_from_position(Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2])); await w(.15); await snap()

func burns(L) -> void: ## bad air, as the player sees it
	P().inv.rebreather = false; await at(L.m("gasc"), L.m("gasc") + Vector3(0, 1.5, 6)); P().hp = 55; await w(.2); get_tree().paused = true; P().hud.pm.set_shader_parameter("burn", 1.0)
	for i in 3: await snap()

func vaults(L) -> void: ## shut and drilling, then open, seen as the player would
	await w(.3); get_viewport().scaling_3d_scale = .75; var I := Inspector.new(); Inspector.notes = [{"n": 0, "level": "x", "pos": [0, 0, 0]}]; G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false; I.ui.visible = false; var v: Vault = L.vault
	var o: Vector3 = L.m("vltout"); var i: Vector3 = L.m("vltin"); var d := (i - o).normalized(); var s := Vector3(-d.z, 0, d.x); v.p = .42; v.lamp.light_energy = 1.6; v.screen.text = "42%"
	I.cam.look_at_from_position(o - d * 1.3 + s * .9 + Vector3.UP * 1.6, o + d * 1.5 + Vector3.UP * 1.15); I.cam.reset_physics_interpolation(); await w(.4); I.cam.reset_physics_interpolation(); await w(.1); await snap()
	I.cam.look_at_from_position(o + d * .55 - s * .55 + Vector3.UP * 1.5, o + d * 1.5 + s * .1 + Vector3.UP * 1.1); I.cam.reset_physics_interpolation(); await w(.4); I.cam.reset_physics_interpolation(); await w(.1); await snap()
	v._opened(true); await w(.2); I.cam.look_at_from_position(o - d * .9 + s * .35 + Vector3.UP * 1.65, i + Vector3.UP * .9); I.cam.reset_physics_interpolation(); await w(.4); I.cam.reset_physics_interpolation(); await w(.1); await snap()
	I.cam.look_at_from_position(i - d * .5 + Vector3.UP * 1.6, i + d * 1.2 + Vector3.UP * .75); I.cam.reset_physics_interpolation(); await w(.4); I.cam.reset_physics_interpolation(); await w(.1); await snap()

func sewers(L) -> void: ## each gate: shut, half way through emptying, and after
	await w(.3); get_viewport().scaling_3d_scale = .75; var I := Inspector.new(); Inspector.notes = [{"n": 0, "level": "x", "pos": [0, 0, 0]}]; G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false; I.ui.visible = false
	var only := OS.get_environment("GATE")
	for i in 3:
		if only != "" and only != str(i): continue
		var S: Sewer = L.sewers[i]; var o := S.global_position; var out := Vector3(-S.q, 0, 0); S.process_mode = Node.PROCESS_MODE_ALWAYS; S.set_process(false)
		for q in [[2.7, 3.6], [2.7, 30.0]]:
			S.leaf.position.y = S.y0 + q[0]; S.gone = true; S.t = q[1]; S._flow(); I.cam.look_at_from_position(o + out * (4.6 if i < 2 else 3.4) + Vector3(0, 1.75, 1.7), o + Vector3(0, .85, 0) - out * 1.0); I.cam.reset_physics_interpolation(); get_tree().paused = false; await w(1.3); get_tree().paused = true; I.cam.reset_physics_interpolation(); await w(.1); await snap()
		I.cam.look_at_from_position(o + out * .15 + Vector3(0, 1.6, .1), o - out * 5.0 + Vector3(0, .9, 0)); I.cam.reset_physics_interpolation(); await w(.3); await snap()

func quiet4(L) -> void: ## the research floor as it is lit
	await w(.3); get_viewport().scaling_3d_scale = .75; var I := Inspector.new(); Inspector.notes = [{"n": 0, "level": "x", "pos": [0, 0, 0]}]; G.main.inspector = I; G.main.add_child(I); I.step_out(); I.in_game = false; I.ui.visible = false
	if OS.get_environment("OUTSIDE") == "" and get_tree().get_nodes_in_group("creature").is_empty(): L._tuck_in()
	get_tree().paused = false; await w(2.6); get_tree().paused = true
	if OS.get_environment("DARK") != "": I.lamp.visible = false; I.sun.visible = false; L.env.ambient_light_energy = .05 if OS.get_environment("OUTSIDE") == "" else .42; L.env.ambient_light_color = Color(.42, .52, .60) if OS.get_environment("OUTSIDE") == "" else Color(.26, .62, .58)
	for q in OS.get_environment("CAMS").split(";", false):
		var a := Array(q.split(">")[0].split(",")).map(func(z): return float(z)); var b := Array(q.split(">")[1].split(",")).map(func(z): return float(z)); I.cam.look_at_from_position(Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2])); I.cam.reset_physics_interpolation(); await w(.3); I.cam.reset_physics_interpolation(); await w(.1); await snap()

func insp2(_L) -> void: ## the notes list and the aimed-at note
	Inspector.notes = []; for i in 9: Inspector.notes.append({"n": i + 1, "level": ["hub", "mission2"][int(i > 5)], "type": Inspector.TYPES[i % 8], "text": "this locker is sticking through the wall next to the door", "pos": [0, 1.5, 3.0 + i], "cam": [0, 1.7, 0], "yaw": 3.14, "pitch": 0.0, "on": "x", "near": "y", "done": i in [1, 3]})
	var I := Inspector.new(); G.main.inspector = I; G.main.add_child(I); I.step_out(); var c: Vector3 = I.cam.global_position; Inspector.notes[0].pos = Inspector.a3(c - I.cam.global_basis.z * 3.0); I._pins(); await w(.3); await snap(); I._menu(); await w(.4); await snap()

func nvgs(L) -> void: ## night vision, then a pistol aimed one-handed
	var p = L.player; p.god = true; p.riding = false; p.frozen = false; p.global_position = L.m("hall" if L.L.marks.has("hall") else "sort") + Vector3.UP * .1; await w(1.2); L.L.set_group("power", false); p.torch_on = false; p.nvg_on = true; p._torch_refresh(); await w(.8); await snap(); p.rotation.y += PI; await w(.3); await snap(); return
	p.nvg_on = false; p.torch_on = true; p._torch_refresh(); L.ev("_rec", [Net.me(), Transform3D.IDENTITY]); await w(1.0); Input.action_press("aim"); await w(1.6); await snap(); Input.action_release("aim")

func brf(_L) -> void: ## the briefing with its difficulty row
	G.main.show_brief(Callable()); await w(.6); await snap()

func supply(L) -> void: ## the resupply box in the cage, shut and then taken
	await w(.4); L._segs_gone(); L.hoist.n.position.y = 0.0; L.hoist.goal = 0.0; L._landed(); await w(1.4); P().god = true; P().riding = false; P().frozen = false; P().collision_mask = 1; await at(L.hoist.n.global_position + Vector3(.35, .05, -.1), L.hoist.n.global_position + Vector3(-1.43, .66, -.25)); await w(.3); await snap()
	for i in L.find_children("*", "Interact", true, false): if i.prompt == "Take your resupply": i.fire()
	await w(1.0); await snap()

func walk(L) -> void: ## as the player sees it: torch, haze and all. CAMS="x,y,z>x,y,z;..."
	var p = L.player; p.god = true; p.riding = false; p.frozen = false; p.torch_on = true; p._torch_refresh(); for c in get_tree().get_nodes_in_group("creature"): c.queue_free()
	for q in OS.get_environment("CAMS").split(";"):
		var a := q.split(">"); var v := func(s): var f = s.split_floats(","); return Vector3(f[0], f[1], f[2])
		await at(v.call(a[0]), v.call(a[1])); await w(.6); await snap()

func tour(_l) -> void: ## many views of many levels in one go: /tmp/tour.json = [[level, cp, "bright"|"walk", x, y, z, tx, ty, tz, file], ...]
	for q in JSON.parse_string(FileAccess.get_file_as_string("/tmp/tour.json")):
		if G.main.where != q[0]: get_tree().paused = false; G.main.go(q[0], int(q[1])); await w(3.0)
		var L = G.level; var p: Player = G.player; p.god = true; p.riding = false; p.frozen = false; var a := Vector3(q[3], q[4], q[5]); var b := Vector3(q[6], q[7], q[8])
		var c: Camera3D = L.get_node_or_null("TourCam")
		if c == null: c = Camera3D.new(); c.name = "TourCam"; L.add_child(c); c.fov = 78; c.far = 300; c.near = .03; var o := OmniLight3D.new(); o.omni_range = 26; o.light_energy = 2.2; o.omni_attenuation = .7; c.add_child(o); L.L.set_group("power", true); for x in get_tree().get_nodes_in_group("creature"): x.queue_free()
		L.env.volumetric_fog_enabled = false
		if q[2] == "walk": c.current = false; c.get_child(0).visible = false; p.cam.current = true; p.hud.visible = true; p.vm.visible = true; p.torch_on = q[0].begins_with("mission") and q.size() < 12; p._torch_refresh(); L.env.volumetric_fog_enabled = true; L.murk(false); await at(a, b); await w(.5)
		else: p.hud.visible = false; p.vm.visible = false; p.torch.visible = false; c.current = true; c.get_child(0).visible = true; c.position = a; c.look_at(b, Vector3.UP if absf((b - a).normalized().y) < .98 else Vector3.FORWARD); L.env.ambient_light_energy = .9; L.env.fog_enabled = false; await w(.15)
		await snap(); DirAccess.rename_absolute("/tmp/g%d.jpg" % k, q[9])

func rc(L) -> void:
	await w(1.0); var p := P(); p.torch_on = true; p._torch_refresh(); L.mind.set_physics_process(false); L.hud.visible = false
	await at(Vector3(-38.4, 0, -37.0), Vector3(-39.5, .9, -43)); await snap()      # 1 wash house: boots and troughs
	await at(Vector3(-35.5, 0, -40.5), Vector3(-41, .5, -37)); await snap()        # 2 wash house: bench, cloths
	await at(Vector3(14.0, 0, -39.0), Vector3(20, 1.0, -39.5)); await snap()       # 3 store
	for i in 3: L._throw(i, true)
	await at(Vector3(-38.3, 0, -28), Vector3(-38.3, 1.3, -40)); await snap()       # 4 lit passage to the wash house
	L.prints.lay(Vector3(0, 0, -6), Vector3(0, 0, 1), 0); for i in 8: L.prints.lay(Vector3(0, 0, -6.0 + i * .6), Vector3(0, 0, 1), i)
	await at(Vector3(0, 0, -.6), Vector3(0, 0, -4)); await snap()                   # 5 prints
	await at(Vector3(0, 0, -30), Vector3(0, 1.2, -36)); L.mind.set_physics_process(false); L.mind._brick(p); await snap()  # 6 looking on up the street
	await at(Vector3(0, 0, -30), Vector3(0, 1.3, -20)); await snap()                # 7 the way back, bricked up

func cp_(L) -> void:
	await w(1.5); var p := P(); L.hud.visible = false
	await at(L.m("start"), Vector3(0, 3.0, -9)); await snap()                              # 1 arriving: the headframe
	await at(Vector3(0, 0, 9.5), Vector3(0, 2.0, -6)); await snap()                       # 2 the camp from the barracks
	await at(Vector3(-3.0, 0, -1.0), Vector3(-10, 1.0, -3.2)); await snap()               # 3 command tent
	await at(Vector3(3.0, 0, -1.0), Vector3(10, 1.0, -3.0)); await snap()                 # 4 armoury
	await at(Vector3(-4.0, 0, 4.0), Vector3(-10, 1.0, 4.8)); await snap()                 # 5 quartermaster
	await at(Vector3(0, 0, 8.8), Vector3(0, .6, 14)); await snap()                        # 6 barracks

func ui2(_L) -> void:
	await w(1.5); G.progress.accepted = false; G.main.show_brief(Callable()); await w(.6); await snap(); G.main.menus.clear(); G.main._menu_closed()
	G.main.show_desk(TradeUI.new(), Callable()); await w(.6); await snap(); G.main.find_children("*", "TradeUI", true, false)[0].queue_free(); await w(.3)
	G.main.show_operator(Callable()); await w(1.0); await snap()

func ns(L) -> void:
	await w(1.0); var p := P(); p.torch_on = true; p._torch_refresh(); L.mind.set_physics_process(false); L.hud.visible = false
	await at(Vector3(0, 0, -3), Vector3(0, 1.3, -12)); await snap()                       # 1 first lane
	await at(Vector3(1.6, 0, -13.0), Vector3(-1.6, .7, -16)); await snap()                # 2 kitchen
	await at(Vector3(-9.6, 0, -23.8), Vector3(-14, .6, -28)); await snap()                # 3 bunks
	await at(Vector3(-9.0, 0, -38.8), Vector3(-15, 1.0, -44)); await snap()               # 4 court and well
	await at(Vector3(-1.2, 0, -41), Vector3(5, 1.2, -41)); await snap()                   # 5 drying house
	var man := LongMan.new(); man.position = Vector3(-9.5, .05, -53.5); man.rotation.y = -PI / 2; L.add_child(man); man.set_physics_process(false)
	await at(Vector3(-5.0, 0, -53.5), Vector3(-9.5, 1.4, -53.5)); man.man.limbs.stare = 1.0; man.man.limbs.at = p.cam.global_position; await snap()   # 6 him in the long lane
	await at(Vector3(-19.6, 0, -53.0), L.pruitt.bone("head").origin); await snap()        # 7 Pruitt
	L.pruitt.limbs.stare = 1.0; L.pruitt.limbs.at = p.cam.global_position
	await at(Vector3(-21.6, 0, -55.6), L.pruitt.bone("head").origin); await snap()        # 8 close

func brief(L) -> void:
	G.progress.mission1 = true; G.progress.accepted = false; G.progress.sel = 1; G.main.show_brief(Callable()); await w(.6); await snap()
	for i in 2: await snap()

func drillpage(L) -> void:
	G.progress.mission1 = false; G.progress.accepted = false; G.progress.drill = false; G.main.show_brief(Callable()); await w(.4); G.main.menus.briefing(Callable(), G.DRILL); await w(.6); await snap(); G.main.menus.briefing(Callable()); await w(.6); await snap()
func drill(L) -> void:
	await w(1.0); var p: Player = G.player
	var l: Dictionary = G.DEFAULT.duplicate(true); p.equip(l); p.disarm(false)
	L._barrier()
	for x in [-2.2, 0.0, 2.2]: L._plate(Vector3(x, 0, -4.6), 20.0)
	p.global_position = Vector3(0, .05, 0.4); p.face(Vector3(0, 1.0, -4.6)); await w(1.0); await snap()

func notes31(L) -> void: ## where the map notes of 31 December were written
	var p: Player = G.player; p.god = true; L.set_process(false)
	for g in ["a", "b", "c"]: L._group(g, true)
	for q in [[Vector3(-35.6, .05, -38.3), Vector3(-35.6, 1.3, -36.0)], [Vector3(-28.9, .05, -24.2), Vector3(-39.5, 1.9, -24.6)]]:
		p.global_position = q[0]; p.face(q[1]); p.head.rotation.x = -.15 if q[0].x < -33 else .05; p.torch_on = true; p._torch_refresh(); L.env.ambient_light_energy = 1.6; L.env.tonemap_exposure = 1.8; await w(1.2); await snap()

func melee(L) -> void:
	await w(1.0); var p: Player = G.player
	for id in ["knife", "bat", "spear", "sledge"]:
		var l: Dictionary = G.DEFAULT.duplicate(true); l.side = id; p.equip(l); p.disarm(false); p.select(p.slots.find(id))
		p.global_position = Vector3(0, .05, 0.4); p.face(Vector3(0, 1.3, -4.6)); L.hud.card(""); L.env.ambient_light_energy = 1.5; await w(1.2); await snap()

func swings(L) -> void: ## frames through each kind of blow: drawn back, then windup, contact, follow-through, recovery
	await w(1.0); var p: Player = G.player
	var which := OS.get_environment("SWING").split(",")
	p.global_position = Vector3(0, .05, 0.4); p.face(Vector3(0, 1.3, -4.6)); L.env.ambient_light_energy = 1.5
	for spec in which:
		var id := spec.get_slice(":", 0); var heavy := spec.get_slice(":", 1) == "h"
		var l: Dictionary = G.DEFAULT.duplicate(true); l.side = id; p.equip(l); p.disarm(false); p.select(p.slots.find(id)); await w(.8); L.hud.card("")
		var h: float = G.WEAPONS[id].hit
		for k in [-1.0, h * .62, h, h + .13, h + .34]:
			if k < 0: Input.action_press("fire"); await w(1.6)
			else:
				Input.action_release("fire"); await get_tree().physics_frame; p.wind_up = 0.0; p.trig = false
				p._start("heavy" if heavy else "swing", 1.0); p.hand = 1.0; p.st = k; p.st_flags = {"a": 1}; p.hit_stop = 999.0; await w(.25)
			await snap()
		p.state = ""; p.hit_stop = 0.0
