class_name RollCall
extends Mission
## Mission 1, "Roll Call". The last section made camp on the brick level and stopped answering the morning roll.
## Find their camp, get their lamps burning again, and get back to the cage. Nothing attacks you here. That is the point.
## Checkpoints: 0 the cage, 1 the fuse, 2 generator running, 3 lamps held.

const ROSTER := ["PRUITT 31", "DELGADO 8", "MARSH 17", "OYELARAN 44", "KOVAC 2", "BELL 29", "TANAKA 53", "REYES 11"]
const SWITCH := [["sw_a", "a", "Shaft foot"], ["sw_b", "b", "Wash house"], ["sw_c", "c", "North corner"]]

var mats := {}
var mind: Mind
var prints: Prints
var fuse_at: Interact
var box_i: Interact
var asked := false        ## the sergeant's tin has been opened
var fitted := false
var lamps_on := false
var cans := {}            ## which can -> [model, interact, carrier peer id or 0, poured]
var poured := 0
var thrown := [false, false, false]
var sw_i := []
var gen_i2: Interact
var stalled := false
var cage_i: Interact
var coming := false       ## the cage has been called
var here_ := true         ## the cage is at the bottom
var dead_bulbs := []
var blanket: Node3D
var went_wash := false
func step_ready() -> bool: return asked

func events() -> Array: return super() + ["_fit", "_called", "_tin", "_can", "_can_down", "_poured", "_switch", "_stall", "_restarted", "_cage_leaves", "_cage_called", "_lamp_dies", "_trail", "_cage_back", "_sleeper", "_knock", "_wet"]
func requests() -> Array: return super() + ["_ask_drop"]

func start(c: int) -> void:
	cp = c; dark = true; why = "You stopped answering. The camp has one more empty bed."
	var at: Vector3 = [m0("start"), m0("camp"), m0("lamproom"), m0("lamproom")][mini(c, 3)]; setup("mission1", at + Vector3.UP * .05, 0.0); if Net.on: _spread(at + Vector3.UP * .05)
	mats = Town.dress(self, get_node("Shell"), "mission1")
	player.face([m("table"), m("table"), m("gen"), m("yard")][mini(c, 3)])
	if c > 0 and kept.get("level", "") == "mission1": player.inv = kept.inv.duplicate(); player.ammo = kept.ammo.duplicate(); player.battery = maxf(kept.battery, 55); player.stats = kept.stats.duplicate()
	else: for q in ["mags_c", "mags_s", "mags_m", "shells", "mags_p"]: player.inv[q] = mini(int(player.inv.get(q, 0)), 1) # the army issues one spare
	player.inv.medkit = maxi(1, int(player.inv.get("medkit", 0))); player.hud.dirty = true
	var nav := NavigationRegion3D.new(); if ResourceLoader.exists("res://assets/levels/mission1_nav.res"): nav.navigation_mesh = load("res://assets/levels/mission1_nav.res")
	add_child(nav); player.used.connect(func(w): used[w] = used.get(w, 0) + 1); G.noise.connect(_calm)
	Snd.bed("amb", "amb_deep", -8)
	prints = Prints.new(); add_child(prints); mind = Mind.new(self); add_child(mind); mind.strain = [0.0, .14, .32, .48][mini(c, 3)]
	L.set_group("always", true); for g in ["a", "b", "c"]: _group(g, false)
	hoist = Hoist.wrap(tag("cage_m")); hoist.gate(true, true); hoist.lever.hold = 1.0; hoist.lever.prompt = "Ride the cage up"; hoist.lever.share("up")
	hoist.lever.gate = _lever; hoist.lever.action = _up
	_papers(); _fittings()
	item(m("table") + Vector3(5.2, 0, 4.0), "medkit", "medkit", 1, "Take trauma kit"); item(m("store") + Vector3(-2.5, .6, -1.4), "battery", "battery", 1, "Take battery"); item(m("lamproom") + Vector3(-1.3, .56, 3.0), "battery", "battery", 1, "Take battery"); item(m("wash") + Vector3(4.2, .4, 2.5), "battery", "battery", 1, "Take battery"); item(m("store") + Vector3(1.0, .9, -1.1), "pistolbox", "mags_p", 1, "Take pistol ammunition")
	if c >= 1: asked = true; _got_fuse(true)
	if c >= 2:
		fitted = true; box_i.enabled = false; poured = 2; power = true
		for i in cans: cans[i][3] = true; cans[i][0].visible = false; cans[i][1].enabled = false
	if c >= 3:
		for i in 3: _throw(i, true)
		_cage_gone()
	Net.level_ready()
	if Net.client(): return
	await Net.everyone_ready()
	if not is_instance_valid(self) or not is_inside_tree(): return
	[_to_camp, _to_lamps, _to_switches, _to_cage][mini(c, 3)].call()

# ---- the story, told by the host
func _to_camp() -> void:
	await wait(1.2); say("Captain Rusk", "Section B made camp two streets in. Eight men. Eight days ago they stopped answering roll."); say("Captain Rusk", "Find the camp. Light their lamps. Then you walk back to that cage.")
	objective("Roll call", "Find the last section's camp."); mark(m("camp") + Vector3.UP * 1.6, "CAMP")
	await until(func(): return anyone(func(q): return q.global_position.distance_to(m("camp")) < 6.5)); unmark()
	say("You", "Beds made. Boots gone. Nothing knocked over."); say("You", "Every bed is facing the same way."); await quiet()
	say("Captain Rusk", "The lamps are dead. Their sergeant carried the spare fuse. Find it.")
	objective("Find the spare fuse", "Search the camp. Their sergeant had a tin."); mark(m("tin") + Vector3.UP * .5, "SERGEANT'S TIN")
	await until(func(): return asked); unmark()
	await quiet(); say("Captain Rusk", "Delgado. Right. Wash house is west, past the camp. Don't linger.")
	objective("Find Delgado", "He took the fuse to the wash house, west of the camp."); mark(m("wash_door") + Vector3.UP * 1.6, "WASH HOUSE")
	await until(func(): return anyone(func(q): return q.global_position.distance_to(m("wash")) < 6.0)); unmark()
	say("You", "Eight places. Boots, toes to the wall. Folded kit behind each pair."); say("You", "Seven of them match. One has no boots and nothing folded.")
	await until(func(): return fuse); save_cp(1); _to_lamps()

func _to_lamps() -> void:
	if cp == 1: await wait(1.0)
	ev("_sleeper"); await wait(9.0)
	var n: int = G.appearance.number; ev("_called", [n])
	await wait(5.5)
	say("Captain Rusk", "Say again? ... Nobody on this end called you."); say("Captain Rusk", "Lamp room is east of the yard. Get the fuse in and start the generator.")
	objective("Restore the lamp line", "Fit the fuse in the lamp room, east of the yard."); mark(m("fusebox") + Vector3.UP * .2, "LAMP ROOM")
	await until(func(): return fitted); unmark(); await wait(.8)
	say("You", "The gauge on the generator is on the floor. Dry."); say("Captain Rusk", "Their stores are off the north corner. There'll be fuel. Two cans will do it.")
	objective("Fuel the generator", "Two cans. One was stored east of the north corner. The other was last signed out for the wash house.")
	await until(func(): return poured >= 1); say("Captain Rusk", "One in. One more.")
	await until(func(): return poured >= 2); say("Captain Rusk", "That's enough to start her.")
	objective("Start the generator", "In the lamp room."); mark(m("gen") + Vector3.UP * .6, "GENERATOR")
	await until(func(): return power); unmark(); save_cp(2); _to_switches()

func _to_switches() -> void:
	await wait(2.5); say("You", "Running. Nothing's lit."); say("Captain Rusk", "Their line is in three sections and somebody has pulled all three. Shaft foot, wash house, north corner. Somebody did that from down there.")
	_switch_goal()
	await until(func(): return thrown.count(true) >= 3); unmark()
	await quiet(); say("Captain Rusk", "Three green on the board. Good work. Come home.")
	await wait(7.0); ev("_stall")
	await wait(2.0); say("Captain Rusk", "Board's gone dark. What did you touch?"); say("You", "Nothing. The generator stopped.")
	objective("Restart the generator", "You will not get back through that in the dark."); mark(m("gen") + Vector3.UP * .6, "GENERATOR")
	await until(func(): return not stalled); unmark(); save_cp(3); _to_cage()

func _switch_goal() -> void:
	var left := []; var mk := []
	for i in 3: if not thrown[i]: left.append(SWITCH[i][2]); mk.append([m(SWITCH[i][0]) + Vector3.UP * .2, "SWITCH"])
	objective("Light the three sections", "Still dark: %s." % ", ".join(left)); ev("_mark", [mk])

func _to_cage() -> void:
	await wait(2.0); say("Captain Rusk", "Lamps are back. Now get to the cage and don't stop for anything.")
	objective("Get back to the cage", "Return to the foot of the shaft."); mark(m("cage") + Vector3.UP * 2.0, "CAGE")
	await until(func(): return anyone(func(q): return q.global_position.distance_to(m("cage")) < 7.0)); unmark()
	say("You", "The cage is gone."); say("Captain Rusk", "I never sent it anywhere. ... Winch says it's at the top. There's a call button by the gate.")
	objective("Call the cage", "The button on the back wall of the shaft foot."); mark(m("cage_btn"), "CALL")
	await until(func(): return coming); unmark()
	say("Captain Rusk", "Ninety metres at winch speed. Sit tight.")
	objective("Wait for the cage", "Stay at the foot of the shaft.")
	await _the_wait()

## The longest minute and a half in the game. The lamps go out one at a time, nearest last.
func _the_wait() -> void:
	var lamps: Array = L.light_groups.get("a", []).duplicate()
	lamps.sort_custom(func(a, b): return a.global_position.distance_to(m("cage")) > b.global_position.distance_to(m("cage")))
	var each := 72.0 / maxf(1.0, lamps.size())
	for i in lamps.size():
		await wait(each); ev("_lamp_dies", [i])
		if i == 2: say("You", "That one didn't flicker. It just stopped.")
		if i == lamps.size() - 3: say("Radio", "%s ... you left your bed empty ..." % _num())
		if i == lamps.size() - 2: say("Captain Rusk", "Talk to me. ... Convict, talk to me.")
	await wait(3.0); ev("_trail"); await wait(9.0); ev("_cage_back")
	say("Captain Rusk", "It's down. Get in. Get in now.")
	objective("Ride up", "Everyone into the cage, then pull the lever."); mark(m("cage") + Vector3.UP * 2.0, "CAGE")

# ---- things that happen on every machine
func _num() -> String: return "Number %d" % int(G.appearance.number)
func _called(_n: int) -> void:
	Snd.play("radio_in", -4); Snd.play("whisper", -8, .8); hud.say("Radio", "%s ... roll call ... %s ..." % [_num(), _num()], 4.0); mind.bump(.05)
func _tin() -> void:
	asked = true
	hud.clear_say(); hud.say("You", "No fuse. A scrap of paper: 'Delgado has it. He went to wash.'")
func _got_fuse(quick: bool) -> void:
	fuse = true; if fuse_at: fuse_at.enabled = false
	if not quick: Snd.play("pickup", 0, .8); hud.toast("SPARE FUSE"); mind.bump(.05); mind.force("steps")
func _fit() -> void:
	fitted = true; box_i.enabled = false; Snd.here("lever", m("fusebox"), 0, 1.0, 20, 3.0)
func _start_gen() -> void:
	if stalled: ev("_restarted"); return
	if power or not fitted or poured < 2: return
	G.make_noise(m("gen"), 60.0, player); ev("_power_on", [false])
func _power_on(quick: bool) -> void:
	power = true
	if not quick: Snd.here("genset", m("gen"), 2, 1.0, 60, 8.0); Snd.play("lever", -2, .7)
	_hum(true)
var _gen_snd: AudioStreamPlayer3D
func _hum(on: bool) -> void:
	if is_instance_valid(_gen_snd): _gen_snd.queue_free()
	if on: _gen_snd = Snd.loop3d("genset", tag("gen"), -10, 30)

func _group(g: String, on: bool) -> void:
	L.set_group(g, on); var b: StandardMaterial3D = mats["bulb_" + g]; b.emission_enabled = on; b.emission = Color(1, .62, .28); b.emission_energy_multiplier = 9.0; b.albedo_color = Color(1, .8, .5) if on else Color(.25, .23, .20)
func _light_up(on: bool) -> void:
	lamps_on = on
	for i in 3: _group(SWITCH[i][1], on and thrown[i])

func _switch(i: int) -> void: _throw(i, false)
func _throw(i: int, quick: bool) -> void:
	if thrown[i]: return
	thrown[i] = true; sw_i[i].enabled = false; _light_up(true)
	if quick: return
	Snd.here("breaker" if ResourceLoader.exists("res://assets/audio/breaker.ogg") else "lever", m(SWITCH[i][0]), 0, 1.0, 20, 3.0); hud.toast("SECTION LIT  %d / 3" % thrown.count(true)); mind.bump(.06)
	if Net.client(): return
	_switch_goal()
	match i:
		0: ev("_cage_leaves")
		1: ev("_wet")
		2: ev("_knock")

## Somebody calls the cage while you are throwing the switch beside it.
func _cage_leaves() -> void:
	await wait(1.6)
	if not is_inside_tree(): return
	await until(func(): return not anyone(func(q): return hoist.inside(q.global_position)))
	here_ = false; hoist.lever.enabled = false; hoist.gate(false); hoist.travel(30, 1.6); Snd.here("hoist", m("cage") + Vector3.UP * 3, 0, .8, 60, 8.0)
	hud.say("You", "The winch. Who is calling the cage?")
func _cage_gone() -> void:
	here_ = false; hoist.lever.enabled = false; hoist.gate(false, true); hoist.n.position.y = 30.0; hoist.goal = 30.0

## Water on the floor of the wash house, in the shape of boots, leading from the empty place to the door.
func _wet() -> void:
	var a := m("wash_boot"); var b := m("wash_door")
	await wait(2.0)
	for i in 13:
		if not is_inside_tree(): return
		var p := a.lerp(b, i / 12.0); prints.lay(p, b - a, i); Snd.here("step_water" + str(randi() % 4), p, -10, .8, 25, 3.0); await wait(.55)
	hud.say("You", "Those are wet. I watched them arrive.")

func _knock() -> void:
	await wait(2.5)
	for n in 3:
		if not is_inside_tree(): return
		for i in 3: Snd.here("tapping", m("knock"), 2, .6, 30, 5.0); await wait(.45)
		await wait(1.8)
	hud.say("You", "Three, a gap, three. From inside the wall."); mind.bump(.04); mind.force("figure")

func _stall() -> void:
	stalled = true; power = false; _light_up(false); _hum(false); Snd.play("sting", -8, .6); Snd.here("genset", m("gen"), -4, .5, 60, 8.0); mind.bump(.1); mind.cd = 8.0
func _restarted() -> void:
	stalled = false; power = true; _light_up(true); _hum(true); Snd.here("genset", m("gen"), 2, 1.0, 60, 8.0)

func _cage_called() -> void:
	coming = true; cage_i.enabled = false; Snd.here("hoist", m("cage") + Vector3.UP * 6, 0, .7, 60, 10.0); hoist.travel(0.0, 30.0 / 100.0); mind.cd = 999.0
func _lamp_dies(i: int) -> void:
	var lamps: Array = L.light_groups.get("a", []).duplicate()
	lamps.sort_custom(func(a, b): return a.global_position.distance_to(m("cage")) > b.global_position.distance_to(m("cage")))
	if i >= lamps.size(): return
	var l: Light3D = lamps[i]; l.visible = false; var at := l.global_position
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .037; sm.height = .11; s.mesh = sm; s.material_override = Town.plain(Color(.05, .045, .04), .2); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s); s.global_position = at + Vector3.UP * .04; dead_bulbs.append(s)
	Snd.here("torch", at, -2, .6, 40, 5.0); mind.bump(.025)
	await wait(1.3)
	if is_inside_tree(): Snd.here("cstep" + str(randi() % 4), at + Vector3.DOWN * 2.0, -4, .68, 45, 4.0)
## Prints come out of the dark towards you, and stop just short.
func _trail() -> void:
	var from := m("steps"); var to := m("start") + Vector3(0, 0, -1.0)
	for i in 12:
		if not is_inside_tree(): return
		var p := from.lerp(to, i / 11.0); prints.lay(p, to - from, i); Snd.here("cstep" + str(randi() % 4), p, -5 + i * .4, .68, 30, 3.0); await wait(.62 if i < 9 else 1.1)
	Snd.play("breath", -8, .6)
func _cage_back() -> void:
	here_ = true; hoist.n.position.y = 0.0; hoist.goal = 0.0; hoist.gate(true); hoist.lever.enabled = true
	_light_up(true); for s in dead_bulbs: s.queue_free()
	dead_bulbs.clear(); Snd.here("gate", m("cage"), 0, 1.0, 40, 5.0)

## Someone under a blanket in the camp, until you get close enough to be sure.
func _sleeper() -> void:
	blanket = Node3D.new(); add_child(blanket); blanket.global_position = m("sleeper")
	var mat := Town.cloth(Color(.16, .15, .11))
	for q in [[.20, 1.15, Vector3(0, .05, .12)], [.12, .34, Vector3(0, .05, -.66)], [.10, .60, Vector3(.02, 0, .82)]]:
		var mi := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = q[0]; cm.height = q[1]; mi.mesh = cm; mi.material_override = mat; blanket.add_child(mi); mi.position = q[2]; mi.rotation.x = PI / 2; mi.scale = Vector3(1.6, 1, .72)

# ---- fuel
func _can_model() -> Node3D:
	var n := Node3D.new(); var green := Town.plain(Color(.11, .13, .07), .55, .5); var dk := Town.plain(Color(.03, .03, .03), .6, .4)
	for q in [[Vector3(.17, .40, .32), Vector3(0, .20, 0), green], [Vector3(.185, .30, .045), Vector3(0, .20, 0), green], [Vector3(.04, .035, .20), Vector3(0, .465, -.02), green], [Vector3(.04, .06, .035), Vector3(0, .43, -.11), green], [Vector3(.04, .06, .035), Vector3(0, .43, .07), green], [Vector3(.06, .05, .06), Vector3(0, .42, .125), dk]]:
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[0]; mi.mesh = bm; mi.material_override = q[2]; n.add_child(mi); mi.position = q[1]
	return n
func _fittings() -> void:
	fuse_at = Interact.make(self, m("wash_fuse"), Vector3(.6, .35, .5), "Take the fuse from the folded fatigues", func(): ev("_got_fuse", [false]), .8, true).share("fuse")
	fuse_at.gate = func(): return "" if asked else "Folded army fatigues. DELGADO, stitched inside the collar."
	var tin := Interact.make(self, m("tin") + Vector3.UP * .08, Vector3(.45, .3, .4), "Open the sergeant's tin", func(): ev("_tin"), .6, true).share("tin"); tin.gate = func(): return "" if not asked else "Empty"
	box_i = Interact.make(self, m("fusebox"), Vector3(.8, .9, .5), "Fit the fuse", func(): ev("_fit"), 2.0, true).share("fusebox"); box_i.busy = "Fitting the fuse"; box_i.gate = func(): return "" if fuse else "The fuse is missing"
	for i in 2:
		var at := m("can%d" % i); var mod := _can_model(); add_child(mod); mod.global_position = at
		var it := Interact.make(self, at + Vector3.UP * .25, Vector3(.45, .55, .45), "Pick up the fuel can", func(): _take_can(i), .5).share("can%d" % i)
		it.gate = func(): return "Your hands are full" if player.carrying else ""
		cans[i] = [mod, it, 0, false]
	gen_i2 = Interact.make(self, m("gen"), Vector3(.9, 1.2, 1.6), "Start the generator", _gen_use, 3.5).share("gen")
	gen_i2.says = func(): return "Restart the generator" if stalled else "Pour the fuel in" if player.carrying else "Start the generator"
	gen_i2.gate = func():
		if stalled: return ""
		if not fitted: return "Fit a fuse at the box first"
		if player.carrying: return ""
		if poured < 2: return "The tank is dry. %d more %s." % [2 - poured, "can" if poured == 1 else "cans"]
		return "Already running" if power else ""
	for i in 3:
		var s := Interact.make(self, m(SWITCH[i][0]), Vector3(.8, .9, .5), "Throw the section switch", func(): ev("_switch", [i]), 1.6).share("sw%d" % i); s.busy = "Throwing the switch"
		s.gate = func(): return "Dead. The generator is not running." if not power else ""
		sw_i.append(s)
	cage_i = Interact.make(self, m("cage_btn"), Vector3(.6, .6, .4), "Call the cage", func(): ev("_cage_called"), 1.2).share("call")
	cage_i.gate = func(): return "" if not here_ and not coming and cp >= 3 and not stalled else "The cage is here" if here_ else "Nothing happens"
	for i in 8: # a tag nailed at the foot of every bed
		var nm: String = ROSTER[i]
		Interact.make(self, m("cot%d" % i) + Vector3(0, 1.2, -1.32), Vector3(.3, .5, .25), "Read the tags", func(): hud.clear_say(); hud.say("Tags", "%s.  4th Penal Company.%s" % [nm, "  Somebody has scratched a line under the number." if i == 0 else ""]); mind.bump(.008))

func _gen_use() -> void: ## host
	for i in cans:
		if cans[i][2] == (Net.actor if Net.on else 1) and not stalled: ev("_poured", [i]); return
	_start_gen()
func _take_can(i: int) -> void:
	var who: int = Net.actor if Net.on else 1
	if cans[i][2] != 0 or cans[i][3] or cans.values().any(func(c): return c[2] == who): return
	ev("_can", [i, who])
func _can(i: int, who: int) -> void:
	cans[i][2] = who; cans[i][1].enabled = false
	var mod: Node3D = cans[i][0]
	if who == Net.me():
		player.carrying = mod; player.put_down = _drop; player.select(player.slots.find(player.side)); Snd.play("pickup", 0, .6); hud.toast("FUEL CAN.  HEAVY.")
	else: mod.visible = false
func _drop() -> void:
	var at := player.global_position - player.global_basis.z * .55
	if player._hit(player.global_position + Vector3.UP * .5, at + Vector3.UP * .5): at = player.global_position
	if Net.client(): Net.ask("_ask_drop", [at])
	else: _ask_drop(at)
func _ask_drop(at: Vector3) -> void:
	var who: int = Net.actor if Net.on else 1
	for i in cans: if cans[i][2] == who: ev("_can_down", [i, at])
func _can_down(i: int, at: Vector3) -> void:
	var mod: Node3D = cans[i][0]
	if player.carrying == mod: player.carrying = null; player.put_down = Callable(); if not player.down: player.select(0)
	cans[i][2] = 0; mod.visible = true; mod.global_transform = Transform3D(Basis.IDENTITY, at); cans[i][1].global_position = at + Vector3.UP * .25; cans[i][1].enabled = true
	Snd.here("impact_metal", at, -8, .6, 20, 3.0)
func _poured(i: int) -> void:
	var mod: Node3D = cans[i][0]
	if player.carrying == mod: player.carrying = null; player.put_down = Callable(); player.select(0)
	cans[i][2] = 0; cans[i][3] = true; mod.visible = false; poured += 1; Snd.here("splash", m("gen"), -6, .6, 20, 3.0); hud.toast("FUEL  %d / 2" % poured)
func lost_mate(id_: int) -> void:
	for i in cans: if cans[i][2] == id_: ev("_can_down", [i, Net.mates[id_].global_position])

# ---- what is lying about
func _papers() -> void:
	doc(m("list"), "Roll call, Section B", "Morning roll. Eight names.\n\nDay 1.  Eight present.\nDay 3.  Eight present.\nDay 4.  Seven. Pruitt is not missing. He said goodbye to each of us.\nDay 5.  Five. Same.\nDay 6.  Pruitt answered to his number from the north. We did not go to look.\nDay 7.  Three. Delgado has moved his bed round like the others. Says he sleeps better.\nDay 8.  [i]Nobody has filled in the number.[/i]")
	doc(m("log"), "Sergeant's notebook", "Spare fuse stays in my tin. The box is in the lamp room. The line is in three sections: shaft foot, wash house, north corner.\n\nThe lamps hang crooked. I have re-hung the one over the table twice.\n\nI did not tell them to turn the beds. I went to say something about it and found I had already turned mine.\n\nNobody is frightened. That is the part I want written down. Nobody is frightened at all.")
	doc(m("store") + Vector3(-.4, .05, 2.0), "Stores ledger", "Fuel, 20 litre, x2.\n\nOne signed out to DELGADO for the wash house boiler. He has not brought it back and I will not go and ask.\n\nOne held here.\n\nBlankets, x8. Returned, x7, folded.")
	doc(m("wash") + Vector3(5.0, 1.0, 1.2), "Pencil on a shaving mirror card", "Washed. Folded my kit so the next man does not have to.\n\nIf you are reading this you came looking. That is decent of you.\n\nYou can stop now. It is very comfortable.\n\n- D.")
	Interact.make(self, m("height"), Vector3(.6, .8, .3), "Look at the marks", func(): hud.clear_say(); hud.say("You", "One man's height, cut over nine days. Every mark is higher than the last."); mind.bump(.02))

# ---- going home
func _lever() -> String:
	if not coming or not here_: return "Not until the lamps are done" if here_ else "The cage is not here"
	if Net.on and Net.squad().any(func(q): return not hoist.inside(q.global_position)): return "Waiting for the squad to get in the cage"
	return "" if hoist.inside(player.global_position) else "Get in the cage"
func _up() -> void:
	if not over: ev("_go_up")
func _go_up() -> void:
	if over: return
	over = true; unmark(); hoist.lever.enabled = false; hoist.gate(false); player.god = true; hoist.ride = true; player.riding = true; hoist.travel(30, 3.0); hud.say("Captain Rusk", "Coming up. Count yourselves."); await wait(5.0); hud.fade_out(2.0); await wait(2.3)
	G.progress.mission1 = true; G.progress.sel = G.next(); G.progress.accepted = false; G.progress.runs += 1; G.progress.cash += 600; G.progress.deepest = maxi(int(G.progress.deepest), 90); G.save()
	G.main.show_debrief("ROLL CALL COMPLETE", "Section B's camp is found and its lamp line runs. No bodies. No signs of a struggle.\n\nThe winch log shows the cage called from the bottom twice today. You called it once.\n\n[i]Pay: $600.[/i]", player.stats)

func _physics_process(dt: float) -> void:
	if player == null or over: return
	lvl_t += dt; var p := player.global_position
	if int(lvl_t / 7.0) != int((lvl_t - dt) / 7.0) and randf() < .7: Snd.here("drip" + str(randi() % 3), p + Vector3(randf_range(-6, 6), 2, randf_range(-6, 6)), -8)
	if is_instance_valid(blanket) and near_me(blanket.global_position, 3.6): blanket.queue_free(); Snd.play("whisper", -12, .65); hud.say("You", "...It was flat before I got here. It's still warm."); mind.bump(.05)
	if not went_wash and p.distance_to(m("wash_door")) < 3.0: went_wash = true; mind.force("voice")
func near_me(at: Vector3, r: float) -> bool: return player.global_position.distance_to(at) < r
