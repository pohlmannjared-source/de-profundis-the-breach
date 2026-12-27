class_name Tutorial
extends LevelBase
## The training wing. Every room teaches one thing and does not open until you have done it.
var d := {}
var used := {}
var step := ""
var blast: Bulkhead
var peak := 0.0
var trip := 0
var ball_hits := 0
var ball_blocks := 0
var dry := false
var cr: Creature
var saved: Dictionary
var trial := false

func k(a: String) -> String: return "[color=#ffb84d][b]%s[/b][/color]" % G.key(a)

func start(c: int) -> void:
	cp = c; saved = G.loadout.duplicate(true)
	var s: Array = [["start", 0.0], ["range", 0.0], ["rap_top", 0.0]][clampi(c, 0, 2)]
	setup("tutorial", peek("tutorial", s[0]) + Vector3.UP * .05, 0.0); player.face([m("m1"), Vector3(0, 0, 57), m("rap")][clampi(c, 0, 2)]); player.god = false; Snd.bed("amb", "amb_hub", -12)
	for i in range(1, 11): if i != 5: d[i] = SlideDoor.wrap(tag("d%d" % i), true)
	SlideDoor.wrap(tag("d0"), true); Clean.apply(self) # the door you came in by, and the paint
	blast = Bulkhead.wrap(tag("d5")); player.used.connect(func(w): used[w] = used.get(w, 0) + 1); player.fired.connect(func(w): used["shot_" + w] = used.get("shot_" + w, 0) + 1); G.noise.connect(_heard)
	player.inv = {"mags_c": 3, "shells": 0, "mags_p": 1, "medkit": 1, "flare": 1, "chem": 2, "noisemaker": 2, "charge": 1, "battery": 0, "nvg": true, "rebreather": false, "armour": .3}; player.battery = 30
	player.disarm(c == 0); Interact.make(self, m("end") + Vector3(.6, 1.2, 0), Vector3(1.2, 2, 2), "Leave the training wing", _finish).gate = func(): return "" if step == "end" else "Finish the training first"
	Interact.make(self, m("med") + Vector3.UP * .5, Vector3(.7, 1.0, .7), "Med station: restock trauma kits", func(): player.inv.medkit = 2; Snd.play("heal", -4); hud.toast("2 TRAUMA KITS"))
	_ventilation(); if c == 0: _movement()
	elif c == 1: _open_to(4); _range()
	else: _open_to(6); d[10].locked = false; blast.swing(); _rappel()

func _open_to(n: int) -> void: for i in range(1, n + 1): if d.has(i): d[i].locked = false
# ------------------------------------------------------------------ the rifle in the firing rest
var rest_gun: WeaponModel
var lamp: MeshInstance3D
var lamp_l := OmniLight3D.new()
var muz_l := OmniLight3D.new()

func _firing_rest() -> void:
	rest_gun = WeaponModel.create("carbine", {}); add_child(rest_gun); rest_gun.global_position = m("cannon")
	lamp = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .034; cy.bottom_radius = .036; cy.height = .085; cy.radial_segments = 24; lamp.mesh = cy; var lm := StandardMaterial3D.new(); lm.emission_enabled = true; lm.emission = Color(1, .06, .03); lm.roughness = .25; lamp.material_override = lm; add_child(lamp); lamp.global_position = m("cannon") + Vector3(-.33, .348, -.44)
	lamp.add_child(lamp_l); lamp_l.light_color = Color(1, .10, .05); lamp_l.omni_range = 5.0; add_child(muz_l); muz_l.light_color = Color(1, .72, .4); muz_l.omni_range = 8.0; muz_l.light_energy = 0.0; muz_l.global_position = m("cannon") + rest_gun.muzzle + Vector3(0, .05, -.1); beacon(false)

func beacon(on: bool) -> void: lamp.material_override.albedo_color = Color(.8, .05, .03) if on else Color(.16, .02, .015); lamp.material_override.emission_energy_multiplier = 5.0 if on else 0.0; lamp_l.light_energy = 3.0 if on else 0.0

func rest_fire() -> void:
	var o := m("cannon"); var p := o + rest_gun.muzzle; var to := player.global_position + Vector3.UP * 1.18; var held := player.blocks(o); var hit := to + (p - to).normalized() * (.62 if held else .25)
	Snd.at("carbine", p, -2, 1.0); muz_l.light_energy = 9.0; create_tween().tween_property(muz_l, "light_energy", 0.0, .09)
	FX.burst(p, Vector3.FORWARD, 6, FX.mat("mflash", Color(1, .66, .28), 5.0), .12, 3.0, .06, 0, 25); FX.burst(p, Vector3.FORWARD, 6, FX.mat("smoke2", Color(.5, .5, .5, .10)), .22, 1.6, .9, .4, 30, true); FX.burst(o + Vector3(.03, .02, -.02), Vector3(1, .6, .2), 1, FX.mat("brass", Color(.75, .55, .2), 0.0, false), .012, 2.4, .7)
	var tw := create_tween(); tw.tween_property(rest_gun, "position:z", o.z + .055, .035); tw.tween_property(rest_gun, "position:z", o.z, .22).set_trans(Tween.TRANS_SINE)
	var tr := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(.018, .018, 1.1); tr.mesh = bx; var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tm.albedo_color = Color(4.0, 2.0, .7); tr.material_override = tm; tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(tr); tr.look_at_from_position(p, hit); var t2 := create_tween(); t2.tween_property(tr, "global_position", hit, .085); t2.tween_callback(tr.queue_free)
	await wait(.085); player.hurt(4, o); player.hp = maxf(player.hp, 40)
	if held: FX.burst(hit, (p - to).normalized(), 14, FX.mat("spark", Color(1, .7, .3), 6.0, false), .018, 5.0, .35, -6.0, 55)

func ok(n: int) -> void: if d.has(n): d[n].locked = false; Snd.play("ui_ok", 0, 1, "UI"); Snd.at("beep", d[n].global_position + Vector3.UP * 2)
func card(h: String, t: String) -> void: hud.card("[b][font_size=30]%s[/font_size][/b]\n%s" % [h, t])
func surface_at(p: Vector3) -> String:
	if p.y > -1 and p.z > 21.8 and p.z < 31.4: return "rubber" if p.x > 1.4 and p.x < 3.2 else ("metal" if p.x < -.3 else "")
	return ""

func _heard(pos: Vector3, r: float, src: Node) -> void:
	if step == "noise" and src == player: # the sensors listen the way the creatures do
		for s in ["sens1", "sens2"]:
			if tag(s).global_position.distance_to(pos) < r * .75: trip += 1
	if step == "distract" and src is Throwable and src.kind == "noisemaker" and pos.distance_to(m("s3")) < 3.2: step = "distracted"

func _movement() -> void:
	hud.objective("Training 1: Movement", "Follow the instructions in the top right."); await wait(1.2); say("Lund", "Morning. I'm Lund, I run the training wing. I'm also behind three inches of glass, so take your time.")
	card("LOOK AND MOVE", "Mouse to look, %s%s%s%s to walk.\nWalk to the marker." % [k("fwd"), k("left"), k("back"), k("right")]); mark(m("m1") + Vector3.UP, "HERE"); await until(func(): return near(m("m1"), 1.6)); ok(1)
	mark(m("m2") + Vector3.UP * .5, "UNDER"); card("CROUCH", "Hold %s, or tap %s to stay down.\nCrouched steps are nearly silent.\nGet under the beam." % [k("crouch"), k("crouch_t")]); await until(func(): return player.global_position.z > 12.6)
	card("SPRINT AND LEAN", "%s to sprint. It is fast and very loud.\n%s and %s lean around corners without stepping out.\n\nLean once at the corner ahead." % [k("sprint"), k("lean_l"), k("lean_r")]); mark(m("m3") + Vector3.UP, "HERE"); await until(func(): return absf(player.lean) > .7); await until(func(): return near(m("m3"), 1.9)); ok(2); unmark(); _noise()

func _noise() -> void:
	hud.objective("Training 2: Noise discipline", "Reach the far side without tripping a sensor."); card("NOISE", "The bar at the bottom left is what they hear.\n\nSteel grating is loud. The rubber mat on the left is not.\nWalk softly, or crouch, and watch the bar.")
	await until(func(): return player.global_position.z > 20.6); say("Lund", "Everything down there hunts by ear. This is the most useful room in the building."); step = "noise"; trip = 0; var warned := 0; mark(m("noise_b") + Vector3.UP, "CROSS")
	while true:
		await get_tree().physics_frame
		if trip > 0: trip = 0; Snd.play("ui_bad", 0, 1, "UI"); hud.toast("SENSOR TRIPPED"); warned += 1; hud.fade_out(.25); await wait(.35); player.global_position = m("noise_a") + Vector3.UP * .05; hud.fade_in(.4); await wait(.3); trip = 0; if warned == 1: say("Lund", "Dead. Try the mat, and crouch when you pass the poles.")
		if near(m("noise_b"), 1.8) or player.global_position.z > 30.2: break
	step = "distract"; hud.objective("Training 2: Noise discipline", "Put a noisemaker next to the caged sensor."); mark(m("s3") + Vector3.UP * .6, "LAND IT HERE"); card("NOISEMAKER", "%s throws a noisemaker. Look a little above where you want it.\nOver the fence, by the sensor.\n\nThey will go to it instead of you." % k("noisemaker")); say("Lund", "Quiet is good. Making something else loud is better.")
	while step != "distracted":
		await get_tree().physics_frame
		if player.inv.noisemaker <= 0 and get_tree().get_nodes_in_group("thrown").size() == 0: player.inv.noisemaker = 2; hud.toast("TWO MORE")
		for t in get_tree().get_nodes_in_group("thrown"): if t.t > 5.0 and t.kind == "noisemaker": t.queue_free()
	say("Lund", "There it goes. In the field that buys you about ten seconds."); ok(3); mark(m("dark") + Vector3.UP, "NEXT"); _dark()

func _dark() -> void:
	L.set_group("r3", true); await until(func(): return player.global_position.z > 34.2); unmark(); hud.objective("Training 3: Darkness", "Find a battery and restore power."); await wait(.8); L.set_group("r3", false); dark = true; Snd.play("lever"); env.ambient_light_energy = .015; await wait(.8)
	say("Lund", "Lights are out. They usually are.")
	# battery and breaker are there from the start; the breaker says what is still missing
	var did := {"torch": false, "nvg": false, "cell": false, "done": false}; used.erase("battery"); player.battery = clampf(player.battery, 35, 60); player.inv.nvg = true
	for q in ["bat", "bat2", "bat3", "bat4"]: item(m(q), "battery", "battery", 1, "Take battery")
	var b := tag("panel3"); var br := Interact.make(self, b.global_position + Vector3(-.25, 0, 0), Vector3(.7, 1.1, .8), "Restore power", func(): did.done = true, 1.6, true); lever_tick(br, b)
	br.gate = func():
		if not did.torch: return "First: switch your torch on  [%s]" % G.key("torch")
		if not did.nvg: return "First: try night vision  [%s]" % G.key("nvg")
		if not did.cell: return "First: swap your battery  [%s]" % G.key("battery") if player.inv.battery > 0 else "First: find a spare battery"
		return ""
	var shown := ""
	while not did.done:
		if player.torch_on: did.torch = true
		if player.nvg_on: did.nvg = true
		if used.has("battery"): did.cell = true
		if not did.cell: player.battery = maxf(player.battery, 8.0) # never strand someone in the dark before the lesson is over
		var now := "torch" if not did.torch else "nvg" if not did.nvg else "take" if not did.cell and player.inv.battery <= 0 else "swap" if not did.cell else "power"
		if now != shown:
			shown = now
			match now:
				"torch": card("TORCH  1/4", "%s switches your torch on.\nIt drains the battery." % k("torch"))
				"nvg": card("NIGHT VISION  2/4", "%s for night vision. It sees much further than your torch and gives off no light.\nTry it." % k("nvg"))
				"take": card("BATTERIES  3/4", "There are four spare batteries in this room. Find any one of them.\n\n%s drops a chem-light, %s throws a flare." % [k("chem"), k("flare")]); mark(m("bat") + Vector3.UP * .35, "BATTERY")
				"swap": card("BATTERIES  3/4", "Press %s to swap the new battery in." % k("battery")); unmark()
				"power": card("POWER  4/4", "Good. Now find the breaker by its red light and hold %s." % k("use")); mark(b.global_position + Vector3(-.3, .4, 0), "BREAKER")
		if now == "take": # point at whichever is nearest
			var bs := ["bat", "bat2", "bat3", "bat4"].map(func(q): return m(q)); bs.sort_custom(func(x, y): return x.distance_to(player.global_position) < y.distance_to(player.global_position)); mark(bs[0] + Vector3.UP * .35, "BATTERY")
		await get_tree().physics_frame
	Snd.at("lever", b.global_position); L.set_group("r3", true); dark = false; env.ambient_light_energy = .24; unmark(); ok(4); player.nvg_on = false; player._torch_refresh(); say("Lund", "Well done. Range is next door. That's the fun one."); mark(m("range") + Vector3.UP, "RANGE"); await until(func(): return player.global_position.z > 45); cp = 1; _range()

func _range() -> void:
	if rest_gun == null: _firing_rest()
	hud.objective("Training 4: Live range", "Work through the drills."); unmark(); var l: Dictionary = G.DEFAULT.duplicate(true); l.gear.mags_c = 4; l.gear.charge = 1; l.rebreather = false
	var ts: Array[Target] = []; for i in 5: ts.append(Target.wrap(tag("t%d" % i)))
	if player.no_weapons: card("CARBINE", "Pick up the carbine on the bench."); var mat := Vector3(-3.62, .972, 44.98); mark(mat + Vector3.UP * .3, "CARBINE"); var g := WeaponModel.create("carbine", l.att.carbine); add_child(g); g.lay_flat(mat, .09); var got := [false]; Interact.make(self, mat + Vector3.UP * .1, Vector3(1.0, .3, .5), "Take the carbine", func(): got[0] = true, 0, true); await until(func(): return got[0]); g.queue_free(); Snd.play("bolt")
	var keep: float = player.battery; player.equip(l); player.battery = keep; player.disarm(false); unmark(); say("Lund", "Stay behind the wall and shoot the orange ones. I will know if you shoot anything else.")
	card("FIRE", "%s to aim, %s to fire.\nDrop three targets." % [k("aim"), k("fire")]); mark(m("range") + Vector3.UP, "FIRING LINE"); await until(func(): return player.global_position.z > 46.2); unmark(); await until(func(): return ts.filter(func(t): return not t.up).size() >= 3)
	card("RELOAD", "%s changes the magazine.\nYou carry whole magazines, so a half-empty one is gone when you swap it." % k("reload")); used.erase("reload"); player.ammo.carbine = mini(player.ammo.carbine, 12); await until(func(): return used.has("reload"))
	for t in ts: if not t.up: t.reset()
	card("SIDEARM", "%s for the pistol, %s for your primary.\nThe pistol is all you have on a rope, or with your hands full.\nDrop two targets with it." % [k("w2"), k("w1")]); var c := [0]; var cbs := []
	for t in ts: t.down.connect(func(): if player.wid() == "pistol": c[0] += 1)
	while c[0] < 2:
		await get_tree().physics_frame; if ts.all(func(t): return not t.up): for t in ts: t.reset()
		if player.ammo.pistol == 0 and player.inv.mags_p <= 0: player.inv.mags_p = 1
	say("Lund", "Fine. Now the shield. Through the gap on the right, into the live fire lane, and do not be brave."); l.primary = "shield"; keep = player.battery; player.equip(l); player.battery = keep; card("SHIELD", "The lane on the right is fenced off because the rounds in it are real.\nStep to the marker and hold %s to raise the shield.\nThe clamped rifle downrange fires live rounds when its lamp turns red.\nBlock three shots." % k("aim")); mark(m("shieldspot") + Vector3.UP, "STAND HERE"); await until(func(): return near(m("shieldspot"), 1.4)); unmark(); used.erase("block")
	while used.get("block", 0) < 3:
		await wait(1.6); var p := m("cannon"); if not near(m("shieldspot"), 3.2): continue
		beacon(true); Snd.at("beep", p); await wait(.6); rest_fire(); await wait(.45); beacon(false)
	card("BASH", "%s with the shield knocks them off their feet. Try it once." % k("melee")); await until(func(): return player.state == "melee"); say("Lund", "Good. Leave the shield. You'll choose your own kit upstairs."); await wait(1.0); l.primary = "carbine"; l.att.carbine.muzzle = "suppressor"; keep = player.battery; player.equip(l); player.battery = keep; _breach(ts)

func _breach(_ts: Array) -> void:
	ok(10)
	if player.global_position.x > -8.4:
		hud.objective("Training 5: Breach", "Through the door beside the firing line."); mark(m("stage") + Vector3.UP * 1.2, "STAGING"); await until(func(): return player.global_position.x < -5.6)
		mark(Vector3(-8.2, 1.3, clampf(player.global_position.z, 45.2, 47.2)), "CLIMB"); card("CLIMB", "Walk up to the wall and press %s.\nYou can climb over or onto anything up to chest height.\nYour hands are busy while you do it, and it makes some noise." % k("jump")); await until(func(): return player.global_position.x < -8.5 and player.mant.is_empty()); unmark(); Snd.play("ui_ok", 0, 1, "UI")
	hud.objective("Training 5: Breach", "Get through the bulkhead your own way."); var dp := blast.global_position; mark(m("door_out") + Vector3.UP * 1.2, "BULKHEAD"); card("THE STACK", "Never open a door blind.\nHold %s at the foot of the door to feed a snake camera under it." % k("use"))
	var looked := [false]; Interact.make(self, dp + Vector3(-.35, .25, -.4), Vector3(.8, .5, .6), "Feed snake camera", func(): snake(m("door_in") + Vector3(0, .35, .6), m("door_in") + Vector3(0, .9, 6)); looked[0] = true; peeked = true, .8); peeked = false
	door_ways(blast, dp + Vector3(0, 1.2, -.45), dp + Vector3(.62, .8, -.4), Vector3.FORWARD); await until(func(): return looked[0]); await until(func(): return not snaking)
	card("QUIET OR LOUD", "Hold %s on the wheel: slow and quiet.\nOr set a [b]breaching charge[/b] on the frame and back well away.\n\nThree orange targets inside. One of ours, too." % k("use")); say("Lund", "Wheel is quiet. The charge is not. There's no wrong answer in here. There is down there.")
	var hs: Array[Target] = []; for i in 3: hs.append(Target.wrap(tag("h%d" % i)))
	await until(func(): return blast.open); unmark(); hud.objective("Training 5: Breach", "Clear the room."); await until(func(): return hs.all(func(t): return not t.up)); say("Lund", "Clear. And you didn't shoot Mercer. He'll be so pleased."); ok(6); mark(m("rap_top") + Vector3.UP, "SHAFT"); await until(func(): return player.global_position.z > m("rap_top").z - 2.7); cp = 2; _rappel()

func door_ways(bk: Bulkhead, wheel_at: Vector3, charge_at: Vector3, back: Vector3) -> void:
	var w := Interact.make(self, wheel_at, Vector3(.7, .7, .5), "Turn the wheel (quiet)", Callable(), 3.6, true).share("wheel"); var ch := Interact.make(self, charge_at, Vector3(.5, .6, .5), "Set breaching charge (loud)", Callable(), 1.6, true).share("charge"); var last := [0.0]
	w.tick = func(p): bk.turn(p); if p - last[0] > .5 or p < last[0]: last[0] = p; Snd.here("wheel", wheel_at, -4); G.make_noise(wheel_at, 5.0, player)
	w.silent = true
	w.gate = func(): return door_gate()
	w.action = func(): ch.enabled = false; ev("_swing"); ch.gate = func(): return charge_gate() if charge_gate() != "" else "" if player.inv.charge > 0 else "No breaching charge"
	ch.gate = func(): return charge_gate() if charge_gate() != "" else "First: look under the door with the snake camera" if not peeked else "" if player.inv.charge > 0 else "No breaching charge"
	ch.action = func(): w.enabled = false; Net.give(Net.actor, "charge", -1); ev("_charge_set", [charge_at, back])

func _swing() -> void: blast.swing()
func _charge_set(charge_at: Vector3, back: Vector3) -> void:
	var bk := blast; var g: Node3D = LevelLoader.fetch("charge").instantiate(); add_child(g); g.global_position = charge_at + back * -.28; g.look_at(g.global_position - back, Vector3.UP); Snd.here("charge_set", charge_at); hud.toast("CHARGE SET  -  GET BACK"); _fuse(bk, g)

var peeked := true
func charge_gate() -> String: return ""
func door_gate() -> String: return "" if peeked else "First: look under the door with the snake camera"
func _fuse(bk: Bulkhead, g: Node3D) -> void:
	for i in 5: await wait(.9 - i * .12); Snd.here("arm" if i == 4 else "beep", g.global_position, 2, 1.0 + i * .08)
	await wait(.35); g.queue_free(); bk.blast()

var snaking := false
func snake(at: Vector3, to: Vector3) -> void: ## picture-in-picture view from the far side of a door
	if snaking: return
	snaking = true; var c := CanvasLayer.new(); c.layer = 6; add_child(c); var pn := PanelContainer.new(); pn.theme = UI.theme(); pn.set_anchors_preset(Control.PRESET_CENTER); c.add_child(pn); var v := VBoxContainer.new(); pn.add_child(v); UI.label(v, "SNAKE CAMERA  /  THERMAL ASSIST        MOVE MOUSE TO PAN,  F TO WITHDRAW", 19, UI.LINE); var sc := SubViewportContainer.new(); sc.custom_minimum_size = Vector2(800, 460); sc.stretch = true; v.add_child(sc); var sv := SubViewport.new(); sc.add_child(sv); pn.position = -Vector2(426, 270) + get_viewport().get_visible_rect().size * .5
	var cam := Camera3D.new(); cam.fov = 95; cam.near = .03; sv.add_child(cam); cam.global_position = at; cam.look_at(to); var li := SpotLight3D.new(); li.light_energy = 2.5; li.spot_range = 14; li.spot_angle = 55; li.light_color = Color(.5, 1, .8); cam.add_child(li); player.frozen = true; player.look_locked = true; player.vm.visible = false; Snd.play("nvg"); var y := cam.rotation.y; var x := cam.rotation.x; var mp := Vector2.ZERO; await wait(.4)
	while not Input.is_action_just_pressed("use") and not auto_skip:
		mp += Input.get_last_mouse_screen_velocity() * .000035; mp = mp.clamp(Vector2(-.9, -.4), Vector2(.9, .4)); cam.rotation = Vector3(x - mp.y, y - mp.x, 0); await get_tree().process_frame
	c.queue_free(); player.frozen = false; player.look_locked = false; player.vm.visible = not player.no_weapons; Snd.play("torch"); await get_tree().process_frame; snaking = false
var auto_skip := false

func _rappel() -> void:
	hud.objective("Training 6: Descent", "Go down the shaft on the rope."); unmark(); mark(m("rap_top") + Vector3.UP * .8, "ANCHOR"); card("ROPE", "Hold %s at the edge to clip on.\nThen %s goes down, %s goes up, %s goes down fast.\n\nYour hands are busy. You have the pistol." % [k("use"), k("back"), k("fwd"), k("sprint")]); var p := m("rap"); if player.no_weapons: player.disarm(false)
	rope_line(p, p.y + 2.3, m("rap_bot").y); var it := Interact.make(self, m("rap_top") + Vector3(0, .9, .75), Vector3(2.4, 1.6, 1.0), "Clip onto the rope", Callable(), .8); it.action = func(): player.attach_rope(p, .2, m("rap_bot").y + .05, func(): pass, func(): player.global_position = m("rap_top") + Vector3.UP * .1)
	Interact.make(self, m("rap_bot") + Vector3(0, 1.2, 0), Vector3(.5, 1.6, .5), "Clip on and climb", func(): player.attach_rope(p, .2, m("rap_bot").y + .05, func(): pass, func(): player.global_position = m("rap_top") + Vector3.UP * .1), .6)
	await until(func(): return player.global_position.y < -9.6 and player.rope.is_empty()); unmark(); say("Lund", "That's ten metres. The one on Level 640 is sixteen, and it isn't this clean."); _air()

func rope_line(p: Vector3, a: float, b: float) -> void:
	var r := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .011; c.bottom_radius = .011; c.height = a - b; r.mesh = c; r.material_override = load("res://materials/rope.tres"); add_child(r); r.global_position = Vector3(p.x, (a + b) * .5, p.z)

var gasfog: FogVolume
func _ventilation() -> void:
	gasfog = FogVolume.new(); gasfog.size = Vector3(5, 2.6, 13); var fm := FogMaterial.new(); fm.density = .35; fm.albedo = Color(.75, .70, .35); gasfog.material = fm; add_child(gasfog); gasfog.global_position = m("gasc") + Vector3.UP * 1.2; Snd.loop3d("gas", gasfog, -10, 16)

func _air() -> void:
	hud.objective("Training 7: Atmosphere", "Get through the dead air."); card("REBREATHER", "Take the rebreather from the crate, then press %s to put it on.\nIt has a few minutes of air. Take it off when you don't need it." % k("mask")); var a := [false]; var g: Node3D = LevelLoader.fetch("rebreather").instantiate(); add_child(g); g.global_position = m("reb") + Vector3.UP * .08; mark(m("reb") + Vector3.UP * .3, "REBREATHER")
	Interact.make(self, m("reb") + Vector3.UP * .1, Vector3(.6, .5, .6), "Take the rebreather", func(): a[0] = true; g.queue_free(); player.inv.rebreather = true; Snd.play("pickup"), 0, true); await until(func(): return a[0]); unmark(); await until(func(): return player.mask_on); ok(7); card("DEAD AIR", "Watch the oxygen bar. If it falls, your mask is off or empty.\nGo straight through."); mark(m("gasc") + Vector3(0, 1, 7.5), "THROUGH"); await until(func(): return player.global_position.z > m("gasc").z + 5.0)
	ok(8); player.hp = minf(player.hp, 58); hud.pain = .6; Snd.play("impact_flesh"); unmark(); used.erase("medkit"); if player.inv.medkit < 1: player.inv.medkit = 1
	card("TRAUMA KIT", "A pipe clipped you on the way out. It happens.\n%s uses a trauma kit. You can only shuffle while you do it.\n\nYou can take the mask off now: %s" % [k("medkit"), k("mask")]); await until(func(): return used.has("medkit")); _specimen()

func _physics_process(_dt: float) -> void:
	if player == null: return
	player.in_low_o2 = absf(player.global_position.z - m("gasc").z) < 6.4 and player.global_position.y < -8
	if player.global_position.y < -14: player.global_position = m("rap_bot") + Vector3.UP * .2

func _specimen() -> void:
	hud.objective("Training 8: The specimen", "Go to the glass."); mark(m("obs") + Vector3.UP * 1.2, "GLASS"); card("", ""); hud.card(""); cr = Creature.spawn(m("cr") + Vector3.UP * .1, Creature.WANDER, PI); cr.glass = true; cr.roam = 1.6; cr.hearing = 1.0; await until(func(): return near(m("obs"), 2.6)); unmark()
	say("Lund", "This one walked into the Level 400 station on its own. We call them husks."); say("Lund", "No eyes. Look at the sides of the head, behind the jaw. That's all it needs."); await quiet(); card("STAND STILL", "It cannot see you or your torch.\nStop moving completely. Let it settle for six seconds.")
	await until(func(): return player.still_t > 6.0 and player.stats.time - player.last_noise_t > 5.0); say("Lund", "See? As far as it knows, the room is empty."); await quiet(); card("NOW MAKE A NOISE", "Sprint, jump, hit something. Anything."); cr.hearing = 3.0; await until(func(): return player.noise_level > 8.0); cr.st = Creature.HUNT; cr.target = m("obs") + Vector3(0, 0, 1.5); cr.heard_t = 0; Snd.at("cr_scream0", cr.global_position, 6); await wait(1.0)
	for i in 3: Snd.at("shield_hit", m("obs") + Vector3(0, 1.2, 1.6), 3, .8); player.shake = .7; cr.rig.strike = .5; await wait(.45); cr.rig.strike = 0.0; await wait(.25)
	say("Lund", "Everybody flinches."); say("Lund", "If they lose you, stand still. If they find you, don't stop shooting. That's the whole course."); step = "end"; ok(9); cr.st = Creature.LISTEN; card("TRAINING COMPLETE", "Take the lift back to operations."); hud.objective("Training complete", "Take the lift."); mark(m("end") + Vector3.UP * 1.4, "LIFT")

func _finish() -> void:
	if over: return
	over = true; G.progress.tutorial = true; G.save(); player.frozen = true; Snd.play("lever"); hud.fade_out(1.0); await wait(1.3); G.main.go("hub")
