class_name Drill
extends LevelBase
## Basic training in the yard of the army camp: an ordinary infantry drill, run fast, for an ordinary enemy.
## It teaches the controls, and that is all it teaches. Nothing in it is any use against what is down the shaft.

var used := {}
var steel: Array[Target] = []
var near_plate: Target
var lamps: Array[Light3D] = []

func k(a: String) -> String: return "[color=#ffb84d][b]%s[/b][/color]" % G.key(a)

func start(_c: int) -> void:
	setup("hub", peek("hub", "start") + Vector3.UP * .05); Town.dress(self, get_node("Shell"), "hub"); _night()
	player.face(Vector3(0, 1.6, -9)); player.disarm(true); player.god = true; player.used.connect(func(w): used[w] = used.get(w, 0) + 1)
	Snd.bed("amb", "amb_hub", -12); Snd.bed("wind", "wind", -14); Snd.bed("music", "", 0, "Music")
	_range_light(); _course()

func _night() -> void:
	env.background_color = Color(.006, .009, .016); env.ambient_light_color = Color(.36, .46, .66); env.ambient_light_energy = .55; env.tonemap_exposure = 1.5; env.volumetric_fog_density = .009; env.fog_enabled = false
	var moon := DirectionalLight3D.new(); moon.rotation = Vector3(-.75, -.6, 0); moon.light_color = Color(.55, .66, .95); moon.light_energy = .65; moon.shadow_enabled = true; add_child(moon)
	L.set_group("always", true)

func _card(h: String, t: String) -> void: hud.card("[b][font_size=30]%s[/font_size][/b]\n%s" % [h, t])
func _step(title: String, line: String) -> void: hud.objective("Basic training: " + title, line); Snd.play("ui_ok", -4, 1.0, "UI")
func _go_to(p: Vector3, name_: String) -> void: mark(p + Vector3.UP * 1.3, name_)

func _box(at: Vector3, size: Vector3, col: Color, parent: Node = self, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; mi.mesh = b; var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = .85; mi.material_override = mt; parent.add_child(mi); mi.position = at
	if solid:
		var s := StaticBody3D.new(); s.collision_layer = 1; s.set_meta("surf", "wood"); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size; c.shape = sh; s.add_child(c); mi.add_child(s)
	return mi

## Two rows of stores crates across the yard, with one plain box to walk into and climb.
func _barrier() -> void:
	var one: Node3D = LevelLoader.fetch("crate").instantiate(); add_child(one); var bb := AABB(); var first := true
	for q in one.find_children("*", "MeshInstance3D", true, false): var b_: AABB = one.global_transform.affine_inverse() * q.global_transform * q.get_aabb(); bb = b_ if first else bb.merge(b_); first = false
	one.queue_free()
	var count := int(ceil(6.0 / bb.size.x))
	for row in 2:
		for i in count:
			var c: Node3D = LevelLoader.fetch("crate").instantiate(); add_child(c); c.position = Vector3(-3.0 + bb.size.x * (i + .5) * (6.0 / (bb.size.x * count)), row * bb.size.y - bb.position.y, 1.6); c.rotation.y = randf_range(-.04, .04)
	var h := bb.size.y * 2.0; var s := _box(Vector3(0, h * .5, 1.6), Vector3(6.0, h, bb.size.z), Color.BLACK); s.transparency = 1.0; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; print("barrier height ", h)

func _range_light() -> void:
	for x in [-2.6, 2.6]:
		var sl := SpotLight3D.new(); add_child(sl); sl.look_at_from_position(Vector3(x, 3.6, 1.0), Vector3(x * .3, .9, -4.0)); sl.light_color = Color(.92, .95, 1.0); sl.light_energy = 12.0; sl.spot_range = 11.0; sl.spot_angle = 38.0; sl.shadow_enabled = true; lamps.append(sl)

## A man-shaped steel plate on a post. Everything the army expects you to meet is this shape.
func _plate(at: Vector3, hp: float, tall := 1.0) -> Target:
	var n := Node3D.new(); add_child(n); n.position = at
	var dk := Color(.36, .38, .29); var wh := Color(.86, .84, .76)
	_box(Vector3(0, .22, 0), Vector3(.08, .44, .08), dk, n, false); _box(Vector3(0, .95 * tall, 0), Vector3(.52, 1.02 * tall, .05), dk, n, false)
	_box(Vector3(0, 1.62 * tall, 0), Vector3(.24, .28, .05), dk, n, false); _box(Vector3(0, 1.10 * tall, .03), Vector3(.22, .24, .01), wh, n, false)
	var t := Target.wrap(n); t.hp = hp; t.body.position.y = 1.0 * tall; var sh: BoxShape3D = t.body.get_child(0).shape; sh.size = Vector3(.52, 1.6 * tall, .08); return t

func _down(list: Array) -> void: await until(func(): return list.all(func(t): return not t.up))

func _course() -> void:
	await wait(1.0); hud.card("[right][b]4TH PENAL COMPANY[/b]\nFIELD INDUCTION\nALLOTTED TIME: 11 MINUTES[/right]")
	say("Okafor", "None of you is a soldier. The army knows. It's given me eleven minutes to fix that.")
	await wait(4.0)
	# moving
	var a := Vector3(-3.5, 0, 4.5); _step("movement", "Get to the marker."); _card("MOVE", "Mouse to look, %s %s %s %s to walk, %s to sprint." % [k("fwd"), k("left"), k("back"), k("right"), k("sprint")]); _go_to(a, "HERE")
	await until(func(): return near(a, 1.4))
	var b := Vector3(3.5, 0, 4.5); say("Okafor", "Good. You can walk. Now walk so nobody sees you."); _step("keep low", "Crouch to the next marker."); _card("CROUCH", "Hold %s, or press %s to stay down." % [k("crouch"), k("crouch_t")]); _go_to(b, "STAY LOW")
	await until(func(): return near(b, 1.4) and player.crouching)
	# climbing
	_barrier(); player.crouch_toggle = false
	say("Okafor", "A wall. The enemy is fond of walls."); _step("obstacle", "Climb over the barrier."); _card("CLIMB", "Stand up, face the barrier and press %s." % k("jump")); _go_to(Vector3(0, 0, .2), "OVER")
	used.erase("mantle"); await until(func(): return used.has("mantle") and player.global_position.z < 1.3 and absf(player.global_position.x) < 3.2)
	unmark(); used.erase("torch"); say("Okafor", "Army torch. It runs off a battery, and the army has counted the batteries."); _step("torch", "Switch your torch on."); _card("TORCH", "%s switches it on and off." % k("torch"))
	await until(func(): return used.has("torch"))
	# shooting
	var l: Dictionary = G.DEFAULT.duplicate(true); l.gear.mags_c = 3; l.gear.mags_p = 0; l.gear.medkit = 1; l.gear.noisemaker = 1; l.side = "wrench"; l.rebreather = false; l.nvg = false
	player.equip(l); player.disarm(false); Snd.play("bolt")
	for x in [-2.2, 0.0, 2.2]: steel.append(_plate(Vector3(x, 0, -4.6), 20.0))
	say("Okafor", "This is a carbine. That is a man. Aim for the middle of him."); _step("weapons", "Knock down all three plates."); _card("SHOOT", "%s to aim, %s to fire.\n\n[i]Manual, page 4: a man struck in the chest stops.[/i]" % [k("aim"), k("fire")])
	await _down(steel)
	used.erase("reload"); say("Okafor", "He stopped. They always stop. Change your magazine."); _step("reload", "Change the magazine."); _card("RELOAD", "%s changes the magazine." % k("reload")); player.ammo.carbine = mini(player.ammo.carbine, 17)
	await until(func(): return used.has("reload"))
	# close in
	near_plate = _plate(Vector3(0, 0, -1.4), 30.0); say("Okafor", "Out of rounds, or too close. You've a pipe wrench. It was cheaper than a bayonet."); _step("close quarters", "Put the near plate down with the wrench."); _card("WRENCH", "%s takes the wrench out. Get close and press %s." % [k("w2"), k("fire")]); _go_to(Vector3(0, 0, -.2), "HIT IT")
	await _down([near_plate]); unmark()
	used.erase("noisemaker"); say("Okafor", "Noisemaker. Issued for rats. Throw it somewhere you are not."); _step("noisemaker", "Throw the noisemaker."); _card("THROW", "%s throws it." % k("noisemaker"))
	await until(func(): return used.has("noisemaker"))
	player.hp = 55.0; hud.dirty = true; used.erase("medkit"); say("Okafor", "Pretend you've been shot."); _step("first aid", "Use a trauma kit."); _card("TRAUMA KIT", "%s uses one. You're slow while you do it." % k("medkit"))
	await until(func(): return used.has("medkit"))
	await _ending()

## The part that is not on the syllabus.
func _ending() -> void:
	_card("", ""); hud.card(""); _step("complete", "Any questions?")
	say("Okafor", "That's the course. You can walk, shoot and bandage. Questions?")
	say("You", "What's down there, Sergeant?")
	say("Okafor", "Gas. Rockfall. Looters, at the very worst. Looters are men, and you've just shown me you can put a man down.")
	await quiet(); await wait(1.0)
	Snd.play("lever"); L.set_group("always", false); env.ambient_light_energy = .03; for q in lamps: q.visible = false
	player.torch_on = false; player._torch_refresh()
	await wait(1.6); Snd.at("board_break", Vector3(0, 0, -9), -14, .45, 40, 6.0); await wait(1.1); Snd.at("board_break", Vector3(0, -2, -9), -10, .4, 40, 6.0); await wait(1.4)
	for t in steel: t.n.queue_free()
	near_plate.n.queue_free(); _plate(Vector3(0, 0, -1.6), 9999.0, 1.22)
	await wait(1.2); L.set_group("always", true); env.ambient_light_energy = .55; for q in lamps: q.visible = true
	Snd.play("lever")
	await wait(2.2); say("Okafor", "... I put those up myself. That one's too tall.")
	say("Okafor", "Which one of you did that?")
	await quiet(); say("Okafor", "Never mind. It isn't in the manual. Dismissed. Get some sleep.")
	await quiet(); await wait(1.0)
	over = true; G.progress.drill = true; G.save(); player.frozen = true; hud.fade_out(1.2); await wait(1.5); G.main.go("hub")
