class_name NarrowStreet
extends Mission
## Mission 2, "The Narrow Street". Section B walked north between houses a shoulder wide. Follow their trail.
## The long-armed man is met here, and so is one of the men you came for.
## Checkpoints: 0 the cage, 1 the key, 2 past him, 3 Pruitt decided.

const TALK := [
	["Pruitt", "...Present."],
	["You", "Pruitt? Number thirty-one? We're from the company."],
	["Pruitt", "I know. I heard your lamps come on. You've got a new number. They always send a new number."],
	["You", "Where's your section?"],
	["Pruitt", "Down. They went to be written down. It is polite to be written down."],
	["You", "Written down where?"],
	["Pruitt", "Under the brick. The stone houses. There is one with drawers, floor to roof, and a drawer for every one of us."],
	["Pruitt", "The dates are in the drawers. Read the dates. Your captain has read them. Ask him which way they run."],
	["Pruitt", "I can't get up. I slept four nights and now I don't fit."],
	["Pruitt", "When I sleep I go longer. I can feel it going north. Please. Before I sleep again. Put me down."]]

var mats := {}
var mind: Mind
var prints: Prints
var trail: Prints
var gates := {}             ## "h3" the drying house, "bar" the barred lane
var key_got := false
var key_i: Interact
var seen_done := false
var first: LongMan
var second: LongMan
var line := 0
var talk_i: Interact
var votes := {}
var choosing := false
var decided := ""           ## "", "down" or "left"
var done_it := false        ## the deed, if it was to be done
var down_i: Interact
var pruitt: Convict
var whisper_t := 20.0

func m0(n: String) -> Vector3: return peek("mission2", n)
func events() -> Array: return super() + ["_key", "_door", "_line", "_choose", "_decided", "_put_down_", "_hail", "_well"]
func requests() -> Array: return super() + ["_ask_vote"]

func start(c: int) -> void:
	cp = c; dark = true; why = "He did not have to reach very far."
	var at: Vector3 = [m0("start"), m0("cp1"), m0("cp2"), m0("cp3")][mini(c, 3)]; setup("mission2", at + Vector3.UP * .05, 0.0); if Net.on: _spread(at + Vector3.UP * .05)
	mats = Town.dress(self, get_node("Shell"), "mission2")
	player.face([m("h1"), m("court"), m("long_mid"), m("cage")][mini(c, 3)] + Vector3.UP)
	if c > 0 and kept.get("level", "") == "mission2": player.inv = kept.inv.duplicate(); player.ammo = kept.ammo.duplicate(); player.battery = maxf(kept.battery, 60); player.stats = kept.stats.duplicate()
	else: for q in ["mags_c", "mags_s", "mags_m", "shells", "mags_p"]: player.inv[q] = mini(int(player.inv.get(q, 0)), 1)
	player.inv.medkit = maxi(1, int(player.inv.get("medkit", 0))); player.hud.dirty = true
	var nav := NavigationRegion3D.new(); if ResourceLoader.exists("res://assets/levels/mission2_nav.res"): nav.navigation_mesh = load("res://assets/levels/mission2_nav.res")
	add_child(nav); player.used.connect(func(w): used[w] = used.get(w, 0) + 1); G.noise.connect(_calm)
	Snd.bed("amb", "amb_deep", -7)
	prints = Prints.new(); add_child(prints); mind = Mind.new(self); add_child(mind); mind.strain = [.08, .24, .36, .5][mini(c, 3)]
	L.set_group("always", true)
	var b: StandardMaterial3D = mats.bulbon; b.emission_energy_multiplier = 6.0
	_trail_prints(); _fittings()
	hoist = Hoist.wrap(tag("cage_m")); hoist.gate(true, true); hoist.lever.hold = 1.0; hoist.lever.prompt = "Ride the cage up"; hoist.lever.share("up"); hoist.lever.gate = _lever; hoist.lever.action = _up
	_pruitt()
	if c >= 1: _key(true); _door("h3", true); seen_done = true
	if c >= 2: mind.walkers = true
	if c >= 3: decided = str(G.progress.get("pruitt", "left")); done_it = true; _settle_pruitt(); _door("bar", true)
	Net.level_ready()
	if Net.client(): return
	await Net.everyone_ready()
	if not is_instance_valid(self) or not is_inside_tree(): return
	[_to_court, _to_long, _to_pruitt, _to_home][mini(c, 3)].call()

# ---- the story, told by the host
func _near(mk: String, r := 3.0) -> bool: return anyone(func(q): return q.global_position.distance_to(m(mk)) < r)

func _to_court() -> void:
	await wait(1.2); say("Captain Rusk", "Your lamps showed something moving north of their camp."); say("Captain Rusk", "Section B left prints. Eight men walking. Follow them and tell me where they stop.")
	objective("Follow the trail", "Eight pairs of boot prints. Stay on them.")
	await until(func(): return _near("h1")); say("You", "Table's laid. Eight bowls. Nothing in them, and nothing spilled.")
	await until(func(): return _near("bunks")); say("You", "They slept here. Every blanket drags the same way, off the north end.")
	await until(func(): return _near("court", 5.0)); say("You", "A yard and a dry well. The prints mill about here, then split."); say("Captain Rusk", "East door's your way north. What's it look like?"); say("You", "Locked from this side. Somebody wanted it to stay shut.")
	objective("Find a way through", "The east door is locked. One set of prints goes west alone.")
	await until(func(): return _near("dhouse", 3.0)); say("You", "Somebody counted days on the wall. There are a lot more than eight.")
	await until(func(): return key_got); save_cp(1); _to_long()

func _to_long() -> void:
	if cp == 1: await wait(1.0)
	await wait(1.0); ev("_well")
	objective("Follow the trail", "The key opens the east door of the yard.")
	await until(func(): return _near("h3", 3.6))
	first = _man(m("seen_at"), PI); first.errand = m("seen_to"); seen_done = true
	await wait(1.5); say("You", "There's a man past the far door.")
	await until(func(): return not is_instance_valid(first) or first.gone_t > 0.0); await wait(2.0)
	say("You", "He walked off west. He left prints. That one is real."); say("Captain Rusk", "Eight names on that section's roll and you've met none of them. There's a gas leak down there. Breathe through your sleeve and keep moving.")
	objective("Follow him", "West, along the long lane.")
	await until(func(): return _near("long_mid", 4.0))
	first = _man(m("man_at"), -PI / 2); first.home = m("man_home")
	await wait(.8); say("You", "He's coming back."); say("Captain Rusk", "The wrench. If he won't stop, break an arm.")
	objective("Stop him", "Bullets only slow him. Break an arm.")
	await until(func(): return not is_instance_valid(first) or first.broken); save_cp(2); _to_pruitt()

func _to_pruitt() -> void:
	mind.walkers = true
	await wait(3.0); say("You", "He looked at the arm. Then he looked sorry, and went."); say("Captain Rusk", "... Keep going. Find the end of the trail.")
	objective("Follow the trail", "It goes on to the last house west.")
	await until(func(): return _near("h4", 4.0))
	ev("_hail")
	await wait(6.0); say("Captain Rusk", "Who answered that?")
	objective("Pruitt", "Speak to him.")
	await until(func(): return decided != "")
	if decided == "down":
		objective("Put him down", "He asked you to."); await until(func(): return done_it)
	await wait(2.0); save_cp(3); _to_home()

func _to_home() -> void:
	if cp == 3: await wait(1.0)
	say("Captain Rusk", "Whatever you saw in there, it's the gas. Put it in your report that way and come home.")
	objective("Get back to the cage", "The barred lane beside Pruitt's house leads back to the yard."); mark(m("cage") + Vector3.UP * 2.0, "CAGE")
	await until(func(): return anyone(func(q): return q.global_position.distance_to(m("h4")) > 9.0))
	second = _man(m("back_at"), PI / 2); second.awake = true
	await until(func(): return _near("court", 8.0)); say("You", "Another one. Between us and the cage.")

func _man(at: Vector3, yaw: float) -> LongMan:
	var c := LongMan.new(); c.position = at + Vector3.UP * .05; c.rotation.y = yaw; add_child(c); return c

# ---- on every machine
func _key(quick: bool) -> void:
	key_got = true; key_i.enabled = false; key_i.get_meta("mesh").visible = false
	if quick: return
	Snd.play("pickup", 0, .9); hud.toast("IRON KEY"); mind.bump(.05); mind.force("steps")
	for i in 3: Snd.here("tapping", m("tally") + Vector3(0, 0, -1.0), 0, .7, 20, 3.0); await wait(.5)
func _door(which: String, quick: bool) -> void:
	var d: Array = gates[which]; if not d[1].enabled: return
	d[1].enabled = false; d[2].collision_layer = 0
	var turn: float = d[0].rotation.y + 1.7
	if quick: d[0].rotation.y = turn; return
	create_tween().tween_property(d[0], "rotation:y", turn, 1.4).set_trans(Tween.TRANS_SINE); Snd.here("door_open", d[0].global_position, -2, .7, 30, 4.0); G.make_noise(d[0].global_position, 12.0, self)
## The well rope, swinging, with nobody near it.
func _well() -> void:
	await wait(.5)
	for i in 4:
		if not is_inside_tree(): return
		Snd.here("creak" + str(i % 2), m("well"), -2, .7, 25, 4.0); await wait(1.3)
func _hail() -> void:
	Snd.play("radio_in", -4); hud.say("Radio", "... Number thirty-one ... roll call ...", 3.0); mind.bump(.04)
	await wait(3.6)
	if is_inside_tree(): Snd.here("voice1", pruitt.bone("head").origin, 2, .7, 20, 3.0); hud.say("Voice", "Present.", 2.0)

# ---- Pruitt
func _pruitt() -> void:
	pruitt = Convict.new(1); add_child(pruitt); pruitt.global_position = m("pruitt") + Vector3(0, .50, -.98); pruitt.rotation.x = PI / 2
	var head := m("pruitt") + Vector3(0, .75, .85)
	talk_i = Interact.make(self, head, Vector3(1.0, .7, 1.0), "Speak to him", _speak, .3).share("pruitt")
	talk_i.gate = func(): return "" if not choosing and decided == "" else "..."
	down_i = Interact.make(self, head, Vector3(1.1, .8, 1.1), "Put him down", func(): ev("_put_down_"), 3.0, true).share("putdown"); down_i.enabled = false; down_i.busy = "Doing what he asked"
func _speak() -> void: ## host
	if decided != "" or choosing: return
	if line < TALK.size(): ev("_line", [line])
	else: ev("_choose")
func _line(i: int) -> void:
	line = i + 1; hud.clear_say(); hud.say(TALK[i][0], TALK[i][1]); mind.bump(.012)
	if TALK[i][0] == "Pruitt": Snd.here("voice1", pruitt.bone("head").origin, 0, randf_range(.66, .74), 20, 3.0)
	if line == TALK.size(): talk_i.prompt = "Answer him"
func _choose() -> void:
	choosing = true; talk_i.enabled = false; votes.clear()
	var extra := "\n\nEveryone votes. If it is even, he is left." if Net.on else ""
	G.main.show_choice("PRUITT, 31", "He has asked you to put him down before he sleeps again.\n\nHe is awake, he knows his number, and he is not trying to hurt anyone." + extra, "DO WHAT HE ASKS", func(): _vote(true), "LEAVE HIM", func(): _vote(false))
func _vote(v: bool) -> void:
	if Net.client(): Net.ask("_ask_vote", [v])
	else: _ask_vote(v)
	if decided == "" and Net.on: hud.say("You", "Waiting for the others.")
func _ask_vote(v: bool) -> void:
	votes[Net.actor if Net.on else 1] = v; _tally()
func _tally() -> void:
	if decided != "" or not choosing: return
	var need := 1 + Net.mates.size() if Net.on else 1
	if votes.size() >= need: ev("_decided", [votes.values().count(true) * 2 > votes.size()])
func lost_mate(id_: int) -> void: votes.erase(id_); _tally.call_deferred()
func _decided(put: bool) -> void:
	decided = "down" if put else "left"; choosing = false; G.progress.pruitt = decided; G.save(); hud.clear_say()
	if put: down_i.enabled = true; hud.say("Pruitt", "Thank you. Be quick. I'm very tired.")
	else: hud.say("Pruitt", "All right. ... All right. I'll try to stay awake."); hud.say("Pruitt", "I'll still be answering."); done_it = true
func _put_down_() -> void:
	down_i.enabled = false; hud.fade_out(.35); await wait(.8)
	if not is_inside_tree(): return
	Snd.play("impact_flesh", -2, .6); await wait(1.6); _settle_pruitt(); hud.fade_in(2.0); done_it = true; mind.bump(.12); hud.say("You", "Thirty-one. ... Nobody answers.")
func _settle_pruitt() -> void:
	down_i.enabled = false; talk_i.enabled = false
	if decided == "down": pruitt.process_mode = Node.PROCESS_MODE_DISABLED

# ---- what is lying about
func _trail_prints() -> void: ## eight pairs of boots went this way; a few of them alone
	trail = Prints.new(); add_child(trail); trail.set_physics_process(false); var n := 0
	for set_ in [["t", 14], ["u", 8]]:
		for i in set_[1] - 1:
			var a := m("%s%d" % [set_[0], i]); var b := m("%s%d" % [set_[0], i + 1]); var d := a.distance_to(b)
			var s := .2
			while s < d and trail.pool.size() < Prints.MAX - 1:
				trail.lay(a.lerp(b, s / d) + Vector3(sin(n * 2.3) * .13, 0, cos(n * 1.7) * .13), b - a, n, .75); n += 1; s += 1.25
func _wood_door(at: Vector3, yaw: float) -> Array: ## [hinge, -, body]
	var h := Node3D.new(); add_child(h); h.global_position = at + Basis(Vector3.UP, yaw) * Vector3(-.56, 0, 0); h.rotation.y = yaw
	var wood := Town.surf("wood", 2); var iron := Town.plain(Color(.06, .05, .04), .6, .7)
	for i in 5: var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.215, 2.0, .055); mi.mesh = bm; mi.material_override = wood; h.add_child(mi); mi.position = Vector3(.11 + i * .224, 1.0, 0)
	for y in [.35, 1.65]: var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.1, .08, .08); mi.mesh = bm; mi.material_override = iron; h.add_child(mi); mi.position = Vector3(.56, y, 0)
	var body := StaticBody3D.new(); body.set_meta("surf", "wood"); body.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.2, 2.1, .14); c.shape = x; body.add_child(c); add_child(body); body.global_position = at + Vector3.UP * 1.05; body.rotation.y = yaw
	return [h, null, body]
func _fittings() -> void:
	var km := Node3D.new(); add_child(km); km.global_position = m("key"); var iron := Town.plain(Color(.10, .08, .06), .5, .8)
	for q in [[Vector3(.012, .12, .012), Vector3(0, -.06, 0)], [Vector3(.012, .012, .03), Vector3(0, -.115, .018)], [Vector3(.012, .05, .05), Vector3(0, .02, 0)]]: var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[0]; mi.mesh = bm; mi.material_override = iron; km.add_child(mi); mi.position = q[1]
	key_i = Interact.make(self, m("key"), Vector3(.35, .45, .45), "Take the key off the nail", func(): ev("_key", [false]), 0, true).share("key"); key_i.set_meta("mesh", km)
	var d := _wood_door(Vector3(-7.92, 0, m("door_h3").z), PI / 2); d[1] = Interact.make(self, Vector3(-7.92, 1.1, m("door_h3").z), Vector3(.5, 1.4, 1.1), "Unlock the door", func(): ev("_door", ["h3", false]), 1.0).share("door_h3")
	gates.h3 = d
	d[1].gate = func(): return "" if key_got else "Locked"
	var zb := m("bar").z; var e := _wood_door(Vector3(m("bar").x, 0, zb), 0.0); e[1] = Interact.make(self, Vector3(m("bar").x, 1.1, zb), Vector3(1.1, 1.4, .5), "Lift the bar", func(): ev("_door", ["bar", false]), .8).share("door_bar")
	gates.bar = e
	e[1].gate = func(): return "" if player.global_position.z < zb else "Barred from the other side"
	item(m("dhouse") + Vector3(-2.0, .6, 1.5), "battery", "battery", 1, "Take battery"); item(m("table_h1") + Vector3(3.4, 0, -.2), "medkit", "medkit", 1, "Take trauma kit"); item(m("bunks") + Vector3(2.5, .55, -3.5), "battery", "battery", 1, "Take battery"); item(m("h4") + Vector3(-4.3, .95, -2.3), "medkit", "medkit", 1, "Take trauma kit")
	doc(m("table_h1") + Vector3(.55, .02, .1), "Folded paper under a bowl", "We stopped here to eat and found we were not hungry.\n\nMarsh laid the table anyway. He said it was for whoever comes after. He counted eight places and then stood there a long time.")
	doc(m("tally") + Vector3(.9, -1.4, -.5), "Section B, torn page", "Pruitt's prints went this way alone, so we came this way.\n\nThere is a key on the wall. The door it fits has been locked from the yard side. Somebody locked him in with the rest of the town, or locked us out.\n\nKovac says leave it. We did not leave it.")
	doc(m("h4") + Vector3(-4.3, .97, -2.0), "Pruitt's pencil", "Day 4. Slept.\nDay 5. Slept. Boots tight.\nDay 6. Sleeves short.\nDay 7. Sleeves short.\nDay 8. Present.\nPresent.\nPresent.\nPresent.")

# ---- going home
func _lever() -> String:
	if decided == "" or not done_it: return "The trail doesn't stop here"
	if Net.on and Net.squad().any(func(q): return not hoist.inside(q.global_position)): return "Waiting for the squad to get in the cage"
	return "" if hoist.inside(player.global_position) else "Get in the cage"
func _up() -> void:
	if not over: ev("_go_up")
func _go_up() -> void:
	if over: return
	over = true; unmark(); hoist.lever.enabled = false; hoist.gate(false); player.god = true; hoist.ride = true; player.riding = true; hoist.travel(30, 3.0); hud.say("Captain Rusk", "Coming up. And convict: it was gas."); await wait(5.0); hud.fade_out(2.0); await wait(2.3)
	G.progress.mission2 = true; G.progress.sel = G.next(); G.progress.accepted = false; G.progress.runs += 1; G.progress.cash += 750; G.progress.deepest = maxi(int(G.progress.deepest), 110); G.save()
	G.main.show_debrief("THE NARROW STREET", "Your report says gas. The captain writes it out again in his own hand so that it says gas properly.\n\n%s\n\nPruitt talked about a house full of drawers, under the brick. The captain did not ask which house.\n\n[i]Pay: $750.[/i]" % ("Pruitt, 31: struck from the roll." if decided == "down" else "Pruitt, 31: still on the roll. This morning, when his number was called, the radio answered."), player.stats)

func _physics_process(dt: float) -> void:
	if player == null or over: return
	lvl_t += dt; var p := player.global_position
	if int(lvl_t / 7.0) != int((lvl_t - dt) / 7.0) and randf() < .6: Snd.here("drip" + str(randi() % 3), p + Vector3(randf_range(-6, 6), 2, randf_range(-6, 6)), -8)
	if int(lvl_t / 19.0) != int((lvl_t - dt) / 19.0) and randf() < .5: Snd.here("creak" + str(randi() % 2), p + Vector3(randf_range(-9, 9), 1.5, randf_range(-9, 9)), -7, randf_range(.6, .9))
	if pruitt and decided != "down": pruitt.limbs.at = player.cam.global_position; pruitt.limbs.stare = 1.0 if p.distance_to(m("pruitt")) < 6.0 else 0.0
